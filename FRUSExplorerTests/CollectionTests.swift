// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SwiftData
import SwiftUI
import PDFKit
import CoreText
import SQLite3
import Vision
import WebKit
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif
@testable import FRUSExplorer

// MARK: - CollectionTests

struct CollectionTests {

    // MARK: - CollectionCreationTest

    @Test("CollectionCreationTest: new collection persists with correct name and project tag")
    func collectionCreation() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let projectId = UUID()
        let collection = Collection(name: "Nixon-Kissinger Backchannel", projectIds: [projectId])
        context.insert(collection)
        try context.save()

        let descriptor = FetchDescriptor<Collection>(
            predicate: #Predicate { $0.name == "Nixon-Kissinger Backchannel" }
        )
        let results = try context.fetch(descriptor)

        #expect(results.count == 1)
        #expect(results.first?.projectIds.contains(projectId) == true)
        #expect(results.first?.createdAt != nil)
    }

    // MARK: - ScopeFilterTest (issue #213)

    @Test("VisibleCollections: the shared scope filter honors showAll / active-project / global")
    func visibleCollectionsScopeFilter() {
        let projectA = UUID()
        let projectB = UUID()
        let inA = Collection(name: "In A", projectIds: [projectA])
        let inB = Collection(name: "In B", projectIds: [projectB])
        let inBoth = Collection(name: "In Both", projectIds: [projectA, projectB])
        let unscoped = Collection(name: "Unscoped", projectIds: [])
        let all = [inA, inB, inBoth, unscoped]

        // (1) showAll == true with an active project → every collection, including ones
        //     whose projectIds excludes the active project. This is the issue #213 default.
        let showingAll = Collection.visibleCollections(all, activeProjectId: projectA, showAll: true)
        #expect(showingAll.count == 4)

        // (2) showAll == false → only collections tagged to the active project.
        let scoped = Collection.visibleCollections(all, activeProjectId: projectA, showAll: false)
        #expect(scoped.map(\.name).sorted() == ["In A", "In Both"])
        #expect(!scoped.contains { $0.name == "In B" })
        #expect(!scoped.contains { $0.name == "Unscoped" })

        // (3) No active project (Global Context) → all, regardless of the showAll flag.
        #expect(Collection.visibleCollections(all, activeProjectId: nil, showAll: false).count == 4)
        #expect(Collection.visibleCollections(all, activeProjectId: nil, showAll: true).count == 4)

        // (4) Pin the #213 default itself: both managers open at all-project scope. Guards
        //     against a silent revert of the @State default that the pure-function checks
        //     above would not catch.
        #expect(Collection.managerDefaultShowAllCollections == true)
    }

    // MARK: - CompositionDefaultsTest

    @Test("CompositionDefaults: a new collection's composition matches the prior export defaults")
    func compositionDefaults() {
        let collection = Collection(name: "Test")
        // These defaults preserve the pre-Phase-1a behavior for existing/new collections.
        #expect(collection.defaultBodyDepth == "full")
        #expect(collection.footnoteStyle == "all")
        #expect(collection.tocStyle == "citation")
        #expect(collection.applyHighlights == false)
        #expect(collection.includeNotes == true)
        #expect(collection.includeWordCloud == false)
        #expect(collection.summaryPromptId == nil)
        // The stored raw values round-trip through the export enums.
        #expect(CollectionBodyDepth(rawValue: collection.defaultBodyDepth) == .full)
        #expect(CollectionFootnoteStyle(rawValue: collection.footnoteStyle) == .all)
        #expect(CollectionToCStyle(rawValue: collection.tocStyle) == .citation)
    }

    // MARK: - CompositionPersistenceTest

    @Test("CompositionPersistence: edited composition survives a save/fetch round-trip")
    func compositionPersistence() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let collection = Collection(name: "Briefing")
        context.insert(collection)
        collection.defaultBodyDepth = CollectionBodyDepth.summaryOnly.rawValue
        collection.footnoteStyle = CollectionFootnoteStyle.sourceNoteOnly.rawValue
        collection.includeNotes = false
        let promptId = UUID()
        collection.summaryPromptId = promptId
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<Collection>()).first
        #expect(fetched?.defaultBodyDepth == "summaryOnly")
        #expect(fetched?.footnoteStyle == "sourceNoteOnly")
        #expect(fetched?.includeNotes == false)
        #expect(fetched?.summaryPromptId == promptId)
    }

    // MARK: - PerEntryBodyDepthTest

    @Test("PerEntryBodyDepth: override wins; nil follows the collection default")
    func perEntryBodyDepth() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let collection = Collection(name: "Mixed")
        collection.defaultBodyDepth = CollectionBodyDepth.full.rawValue
        context.insert(collection)

        let e1 = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: "v1", sortOrder: 0)
        let e2 = CollectionEntry(collectionId: collection.id, documentId: "d2", volumeId: "v1", sortOrder: 1)
        e2.bodyDepthOverride = CollectionBodyDepth.index.rawValue
        context.insert(e1)
        context.insert(e2)
        try context.save()

        // The effective-depth rule used by resolveDocuments: override, else collection default.
        func effective(_ e: CollectionEntry) -> CollectionBodyDepth {
            CollectionBodyDepth(rawValue: e.bodyDepthOverride ?? collection.defaultBodyDepth) ?? .full
        }
        #expect(e1.bodyDepthOverride == nil)
        #expect(effective(e1) == .full)          // nil override → collection default
        #expect(effective(e2) == .index)         // explicit override wins
    }

    // MARK: - WithSummaryTest

    @Test("WithSummary: sets summary text and preserves the per-document body depth")
    func withSummaryPreservesDepth() {
        let doc = CollectionExportDocument(
            documentId: "d1", volumeId: "v1", sortOrder: 0,
            bodyDepth: .summaryOnly, title: "t", bodyText: "body")
        let out = doc.withSummary("A summary.")
        #expect(out.summaryText == "A summary.")
        #expect(out.bodyDepth == .summaryOnly)
        #expect(out.documentId == "d1")
        #expect(out.bodyText == "body")
    }

    // MARK: - EntryKindTest

    @Test("EntryKind: kind/text persist; entryKind accessor round-trips; default is document")
    func entryKindPersistence() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let heading = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 0)
        heading.entryKind = .heading
        heading.text = "Background"
        context.insert(heading)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<CollectionEntry>()).first
        #expect(fetched?.kind == "heading")
        #expect(fetched?.entryKind == .heading)
        #expect(fetched?.text == "Background")

        // A plain document entry defaults to .document.
        let doc = CollectionEntry(collectionId: UUID(), documentId: "d1", volumeId: "v1", sortOrder: 1)
        #expect(doc.entryKind == .document)
    }

    // MARK: - DocumentCountTest (#1358)

    /// `documentCount` counts `.document` entries and nothing else.
    ///
    /// The fixture carries one entry of EVERY authorable kind (iterated from
    /// `CollectionEntryKind.allCases`, so a kind added later joins it without an edit), the first
    /// document added twice more, and a `kind` raw value no build knows — what a newer app version
    /// syncs in. The excerpt quotes a document that is NOT in the collection as a `.document`.
    /// That shape gives every candidate rule a different answer, so no wrong one can pass:
    ///  - this property (`.document` entries): 3;
    ///  - the raw entry count the Collections list row used, `documentEntries?.count`: 8 — the
    ///    fault #1358 photographed as "9 documents" over six;
    ///  - distinct `.document` keys (Project Home's collections sheet): 1;
    ///  - distinct documents with excerpts admitted (the Research sidebar): 2;
    ///  - `.document` entries plus excerpt-only documents, undeduplicated: 4.
    /// The property's contract is that a document added three times counts three times.
    @Test("DocumentCount: counts .document entries only — not headings, prose, excerpts, generated or unknown kinds")
    func documentCountCountsDocumentEntriesOnly() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let collection = Collection(name: "Berlin Crisis")
        context.insert(collection)

        var order = 0
        func add(documentId: String? = nil, _ configure: (CollectionEntry) -> Void) {
            let entry = CollectionEntry(collectionId: collection.id, documentId: documentId ?? "d\(order)",
                                        volumeId: "frus1961-63v14", sortOrder: order)
            configure(entry)
            entry.collection = collection
            context.insert(entry)
            order += 1
        }
        for kind in CollectionEntryKind.allCases {
            // The excerpt quotes a document the collection does not hold as a .document entry.
            add(documentId: kind == .excerpt ? "d99" : (kind == .document ? "d0" : nil)) { $0.entryKind = kind }
        }
        add(documentId: "d0") { $0.entryKind = .document }  // the first document, added again…
        add(documentId: "d0") { $0.entryKind = .document }  // …and a third time
        add { $0.kind = "marginalia" }                      // a newer build's kind: reads .unrecognized
        try context.save()

        // The fixture is what it claims: every authorable kind, one document three times, one unknown.
        let entries = try #require(collection.documentEntries)
        #expect(entries.count == CollectionEntryKind.allCases.count + 3)
        #expect(Set(entries.map(\.entryKind)) == Set(CollectionEntryKind.allCases + [.unrecognized]))
        let documentKeys = entries.filter { $0.entryKind == .document }.map { "\($0.volumeId)/\($0.documentId)" }
        #expect(documentKeys == Array(repeating: "frus1961-63v14/d0", count: 3))
        // ...and every other candidate rule reads a different number from this one.
        #expect(Set(documentKeys).count == 1, "distinct .document keys")
        #expect(ResearchDocumentAggregation.distinctDocumentKeys(in: entries).count == 2,
                "distinct documents with the excerpt admitted")
        let excerptOnly = Set(entries.filter { $0.entryKind == .excerpt }.map(\.documentId))
            .subtracting(entries.filter { $0.entryKind == .document }.map(\.documentId))
        #expect(documentKeys.count + excerptOnly.count == 4, "document entries plus excerpt-only documents")

        #expect(collection.documentCount == 3)

        // A collection with no entries yet reads zero, not a crash or a nil.
        let empty = Collection(name: "Empty")
        context.insert(empty)
        #expect(empty.documentCount == 0)
    }

    // MARK: - ExportItemsTest

    @Test("ExportItems: .documents extracts document payloads in order, dropping headings/prose")
    func exportItemsDocuments() {
        let d1 = CollectionExportDocument(documentId: "d1", volumeId: "v1", sortOrder: 0, title: "t1", bodyText: "")
        let d2 = CollectionExportDocument(documentId: "d2", volumeId: "v1", sortOrder: 1, title: "t2", bodyText: "")
        let items: [CollectionExportItem] = [.heading("Section", level: 1), .document(d1),
                                             .prose(CollectionProse.paragraphs(fromRTF: Data())), .document(d2)]
        let docs = items.documents
        #expect(docs.count == 2)
        #expect(docs.map(\.documentId) == ["d1", "d2"])
    }

    // MARK: - SectionBodyDepthTest (Phase 3c)

    @Test("SectionBodyDepth: cascade — entry override > section (heading) override > collection default")
    func sectionBodyDepthCascade() {
        // Entry override wins over everything.
        #expect(CollectionBodyDepth.resolve(entryOverride: "index", sectionOverride: "summaryOnly",
                                            collectionDefault: "full") == .index)
        // Section (heading) override applies when the entry has none.
        #expect(CollectionBodyDepth.resolve(entryOverride: nil, sectionOverride: "summaryOnly",
                                            collectionDefault: "full") == .summaryOnly)
        // Collection default when neither is set.
        #expect(CollectionBodyDepth.resolve(entryOverride: nil, sectionOverride: nil,
                                            collectionDefault: "index") == .index)
        // A malformed raw value falls back to `.full`.
        #expect(CollectionBodyDepth.resolve(entryOverride: "bogus", sectionOverride: nil,
                                            collectionDefault: "full") == .full)
    }

    @Test("SectionBodyDepth: a heading entry persists a bodyDepthOverride (the section default)")
    func headingSectionOverridePersists() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let heading = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 0)
        heading.entryKind = .heading
        heading.text = "Cuba"
        heading.bodyDepthOverride = CollectionBodyDepth.summaryOnly.rawValue
        context.insert(heading)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<CollectionEntry>()).first
        #expect(fetched?.entryKind == .heading)
        #expect(fetched?.bodyDepthOverride == "summaryOnly")
    }

    // MARK: - ProseRichTextTest

    @Test("ProseRichText: exportRTF for a plain prose entry yields RTF whose plain text matches")
    func proseExportRTFPlain() throws {
        let entry = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 0)
        entry.entryKind = .prose
        entry.text = "Editorial commentary."
        entry.richText = nil
        let rtf = ProseRichText.exportRTF(from: entry)
        #expect(!rtf.isEmpty)
        let ns = try NSAttributedString(data: rtf,
                                        options: [.documentType: NSAttributedString.DocumentType.rtf],
                                        documentAttributes: nil)
        #expect(ns.string == "Editorial commentary.")
    }

    @Test("ProseRichText: concrete bold + colour in RTF round-trips and stays introspectable (export pipeline)")
    func proseRTFFormattingRoundTrips() throws {
        // Simulate what the native editor stores: concrete NSFont bold + coloured text.
        let m = NSMutableAttributedString(string: "Bold red")
        #if canImport(UIKit)
        m.addAttribute(.font, value: UIFont.boldSystemFont(ofSize: 14), range: NSRange(location: 0, length: 4))
        m.addAttribute(.foregroundColor, value: UIColor.red, range: NSRange(location: 5, length: 3))
        #elseif canImport(AppKit)
        m.addAttribute(.font, value: NSFontManager.shared.convert(.systemFont(ofSize: 13), toHaveTrait: .boldFontMask),
                       range: NSRange(location: 0, length: 4))
        m.addAttribute(.foregroundColor, value: NSColor.red, range: NSRange(location: 5, length: 3))
        #endif
        let rtf = try m.data(from: NSRange(location: 0, length: m.length),
                             documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])

        let entry = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 0)
        entry.entryKind = .prose
        entry.richText = rtf
        entry.text = m.string

        let back = try NSAttributedString(data: ProseRichText.exportRTF(from: entry),
                                          options: [.documentType: NSAttributedString.DocumentType.rtf],
                                          documentAttributes: nil)
        var sawBold = false, sawRed = false
        back.enumerateAttributes(in: NSRange(location: 0, length: back.length)) { a, _, _ in
            #if canImport(UIKit)
            if let f = a[.font] as? UIFont, f.fontDescriptor.symbolicTraits.contains(.traitBold) { sawBold = true }
            if let c = a[.foregroundColor] as? UIColor {
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, al: CGFloat = 0
                c.getRed(&r, green: &g, blue: &b, alpha: &al)
                if r > 0.5, g < 0.4 { sawRed = true }
            }
            #elseif canImport(AppKit)
            if let f = a[.font] as? NSFont, f.fontDescriptor.symbolicTraits.contains(.bold) { sawBold = true }
            if let c = (a[.foregroundColor] as? NSColor)?.usingColorSpace(.sRGB), c.redComponent > 0.5, c.greenComponent < 0.4 { sawRed = true }
            #endif
        }
        #expect(sawBold)   // native-editor bold survives store → export
        #expect(sawRed)    // native-editor colour survives store → export
        #expect(entry.text == "Bold red")
    }

    @Test("ProseRichText: a legacy Phase 3b JSON blob exports as RTF (text + bold intact) and migrates the entry")
    func proseLegacyJSONBlobExportsAndMigrates() throws {
        // What a Phase 3b build persisted: the AttributedString's own Codable encoding,
        // with bold carried as Foundation inlinePresentationIntent — not RTF.
        var legacy = AttributedString("Legacy prose survives.")
        if let range = legacy.range(of: "Legacy") {
            legacy[range].inlinePresentationIntent = .stronglyEmphasized
        }
        let blob = try JSONEncoder().encode(legacy)

        let entry = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 0)
        entry.entryKind = .prose
        entry.richText = blob
        entry.text = "Legacy prose survives."

        let ns = try NSAttributedString(data: ProseRichText.exportRTF(from: entry),
                                        options: [.documentType: NSAttributedString.DocumentType.rtf],
                                        documentAttributes: nil)
        #expect(ns.string == "Legacy prose survives.")
        var sawBold = false
        ns.enumerateAttributes(in: NSRange(location: 0, length: ns.length)) { attrs, _, _ in
            #if canImport(UIKit)
            if let font = attrs[.font] as? UIFont, font.fontDescriptor.symbolicTraits.contains(.traitBold) { sawBold = true }
            #elseif canImport(AppKit)
            if let font = attrs[.font] as? NSFont, font.fontDescriptor.symbolicTraits.contains(.bold) { sawBold = true }
            #endif
        }
        #expect(sawBold)   // Phase 3b bold (inlinePresentationIntent) survives the conversion
        // exportRTF heals the store in place: the entry now holds RTF, not the legacy JSON.
        #expect(ProseRichText.decodedRTF(entry.richText ?? Data()) != nil)
    }

    @Test("ProseRichText: an unrecognizable richText blob falls back to the plain text projection")
    func proseUnrecognizableBlobFallsBack() throws {
        let garbage = Data([0x00, 0xFF, 0x13, 0x37])
        let entry = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 0)
        entry.entryKind = .prose
        entry.richText = garbage
        entry.text = "Only the plain projection is left."

        let ns = try NSAttributedString(data: ProseRichText.exportRTF(from: entry),
                                        options: [.documentType: NSAttributedString.DocumentType.rtf],
                                        documentAttributes: nil)
        #expect(ns.string == "Only the plain projection is left.")
        // The unrecognizable blob is left in place (never destroyed), not "migrated".
        #expect(entry.richText == garbage)
    }

    @Test("CollectionProse: a legacy Phase 3b JSON payload decodes to paragraphs — the exporter-side data-loss guard")
    func collectionProseLegacyFallback() throws {
        var legacy = AttributedString("First paragraph.\n\nSecond, emphasized.")
        if let range = legacy.range(of: "emphasized") {
            legacy[range].inlinePresentationIntent = .emphasized
        }
        let blob = try JSONEncoder().encode(legacy)

        let paragraphs = CollectionProse.paragraphs(fromRTF: blob)
        try #require(paragraphs.count == 2)   // blank line still splits paragraphs
        #expect(paragraphs[0].map(\.text).joined() == "First paragraph.")
        #expect(paragraphs[1].map(\.text).joined() == "Second, emphasized.")
        #expect(paragraphs[1].contains { $0.italic && $0.text == "emphasized" })
    }

    // MARK: - ProseLinkTest (Session 2026-07-03: editor Link control)

    /// RTF carrying a `.link` attribute over part of the text, exactly as the editor's
    /// Link control stores it (an `NSURL`-valued attribute, written as an RTF
    /// `HYPERLINK` field).
    private func makeLinkedProseRTF() throws -> Data {
        let m = NSMutableAttributedString(string: "See the archive for details.")
        m.addAttribute(.link, value: URL(string: "https://history.state.gov/frus")!,
                       range: NSRange(location: 4, length: 11))   // "the archive"
        return try m.data(from: NSRange(location: 0, length: m.length),
                          documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
    }

    @Test("ProseLink: a .link attribute survives RTF storage and decodes into span linkURL")
    func proseLinkRTFRoundTripsToSpans() throws {
        let rtf = try makeLinkedProseRTF()

        // The stored blob is valid RTF (the editor's persistence path is unchanged)…
        let entry = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 0)
        entry.entryKind = .prose
        entry.richText = rtf
        entry.text = "See the archive for details."
        let exported = ProseRichText.exportRTF(from: entry)

        // …and the shared decoder exposes the link on exactly the linked span.
        let paragraphs = CollectionProse.paragraphs(fromRTF: exported)
        try #require(paragraphs.count == 1)
        let spans = paragraphs[0]
        #expect(spans.map(\.text).joined() == "See the archive for details.")
        let linked = spans.filter { $0.linkURL != nil }
        try #require(linked.count == 1)
        #expect(linked[0].text == "the archive")
        #expect(linked[0].linkURL == "https://history.state.gov/frus")
        // Unlinked spans stay unlinked.
        #expect(spans.filter { $0.linkURL == nil }.allSatisfy { $0.text != "the archive" })
    }

    @Test("ProseLink: a linked prose span renders as <a href> in HTML, <w:hyperlink> in DOCX, and visible URL text in PDF")
    func proseLinkExportsAcrossFormats() async throws {
        let rtf = try makeLinkedProseRTF()
        let metadata = CollectionExportMetadata(name: "Link Contract", note: nil)
        let items: [CollectionExportItem] = [.prose(CollectionProse.paragraphs(fromRTF: rtf))]

        // HTML (export + live preview share this renderer): a real anchor around the
        // linked text only.
        let htmlURL = try await HTMLCollectionExporter().export(metadata: metadata, items: items)
        let html = try String(contentsOf: htmlURL, encoding: .utf8)
        #expect(html.contains("<a href=\"https://history.state.gov/frus\">the archive</a>"))
        #expect(html.contains("See "))

        // DOCX: a real external hyperlink — <w:hyperlink r:id> + Hyperlink rStyle +
        // TargetMode="External" relationship (the Phase 6 relationship plumbing).
        let docxURL = try await DocxCollectionExporter().export(metadata: metadata, items: items)
        let docx = try Data(contentsOf: docxURL)
        func docxContains(_ s: String) -> Bool { docx.range(of: Data(s.utf8)) != nil }
        #expect(docxContains("<w:hyperlink r:id=\"rId3\">"))
        #expect(docxContains("<w:rStyle w:val=\"Hyperlink\"/>"))
        #expect(docxContains("Target=\"https://history.state.gov/frus\" TargetMode=\"External\""))
        #expect(docxContains("the archive"))

        // PDF: the linked text plus the URL as visible parenthetical text (bare CoreText
        // frame drawing has no link annotations — the documented v1.14 tradeoff).
        let pdfURL = try await PDFCollectionExporter().export(metadata: metadata, items: items)
        let pdfDocument = try #require(PDFDocument(data: try Data(contentsOf: pdfURL)))
        let pdfText = (0..<pdfDocument.pageCount)
            .compactMap { pdfDocument.page(at: $0)?.string }
            .joined(separator: "\n")
        #expect(pdfText.contains("the archive"))
        #expect(pdfText.contains("history.state.gov/frus"))
    }

    @Test("ProseLink: a link with mixed inline formatting prints the PDF URL parenthetical once, after the run — not once per span")
    func proseLinkMixedFormattingPrintsURLOnceInPDF() async throws {
        // One user-applied link over "the archive", with "archive" additionally bolded —
        // the attribute change splits the linked range into two consecutive runs that
        // BOTH carry the linkURL (the PDF v1.18 regression shape: v1.16 printed the
        // visible-URL parenthetical after every span, injecting it mid-phrase).
        let m = NSMutableAttributedString(string: "See the archive for details.")
        m.addAttribute(.link, value: URL(string: "https://history.state.gov/frus")!,
                       range: NSRange(location: 4, length: 11))   // "the archive"
        #if canImport(AppKit)
        m.addAttribute(.font, value: NSFont.boldSystemFont(ofSize: NSFont.systemFontSize),
                       range: NSRange(location: 8, length: 7))    // "archive"
        #else
        m.addAttribute(.font, value: UIFont.boldSystemFont(ofSize: UIFont.labelFontSize),
                       range: NSRange(location: 8, length: 7))    // "archive"
        #endif
        let rtf = try m.data(from: NSRange(location: 0, length: m.length),
                             documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])

        // Precondition: the decoder really does emit multiple spans sharing one linkURL.
        let spans = try #require(CollectionProse.paragraphs(fromRTF: rtf).first)
        #expect(spans.filter { $0.linkURL == "https://history.state.gov/frus" }.count == 2)

        let metadata = CollectionExportMetadata(name: "Link Once", note: nil)
        let pdfURL = try await PDFCollectionExporter().export(
            metadata: metadata, items: [.prose(CollectionProse.paragraphs(fromRTF: rtf))])
        let pdfDocument = try #require(PDFDocument(data: try Data(contentsOf: pdfURL)))
        let pdfText = (0..<pdfDocument.pageCount)
            .compactMap { pdfDocument.page(at: $0)?.string }
            .joined(separator: "\n")
        // The URL appears exactly once — after the whole linked phrase, never mid-phrase.
        let occurrences = pdfText.components(separatedBy: "history.state.gov/frus").count - 1
        #expect(occurrences == 1)
        let normalized = pdfText.replacingOccurrences(of: "\n", with: " ")
        #expect(!normalized.contains("(https://history.state.gov/frus)archive"))
    }

    // MARK: - DocumentNoteAssociationTest

    @Test("DocumentNoteAssociationTest: CollectionEntry stores and retrieves researchNoteId")
    func documentNoteAssociation() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let collection = Collection(name: "Test Collection")
        context.insert(collection)

        let note = ResearchNote(documentId: "d5", volumeId: "vol1", bodyText: "Key insight.")
        context.insert(note)

        let entry = CollectionEntry(
            collectionId: collection.id,
            documentId: "d5",
            volumeId: "vol1",
            sortOrder: 0,
            researchNoteId: note.id
        )
        entry.collection = collection
        context.insert(entry)
        try context.save()

        // Re-fetch entry
        let descriptor = FetchDescriptor<CollectionEntry>(
            predicate: #Predicate { $0.documentId == "d5" }
        )
        let fetched = try context.fetch(descriptor)
        #expect(fetched.count == 1)
        #expect(fetched.first?.researchNoteId == note.id)
    }

    // MARK: - Research-rail Collections membership (Phase E)

    @Test("RailMembershipPredicate: the rail's membership query keeps only kind == \"document\" entries")
    func railMembershipQueryFiltersToDocumentKind() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let collection = Collection(name: "Berlin Crisis")
        context.insert(collection)

        // One real document membership + three decoys of other kinds for the SAME (volume, document).
        // The rail's Collections accordion counts/lists only `.document` entries (owner decision D5):
        // headings / prose / excerpts are composed-collection structure, not document memberships.
        let doc = CollectionEntry(collectionId: collection.id, documentId: "d5", volumeId: "vol1", sortOrder: 0)
        doc.collection = collection
        context.insert(doc)
        for (i, kind) in [CollectionEntryKind.heading, .prose, .excerpt].enumerated() {
            let decoy = CollectionEntry(collectionId: collection.id, documentId: "d5", volumeId: "vol1", sortOrder: i + 1)
            decoy.collection = collection
            decoy.entryKind = kind
            context.insert(decoy)
        }
        try context.save()

        // Fetch with the PRODUCTION predicate (shared with the rail's `memberships` @Query) so this
        // test breaks if the shipped filter is ever weakened — not a hand-copy that could drift.
        let descriptor = FetchDescriptor<CollectionEntry>(
            predicate: ResearchRailView.membershipPredicate(volumeId: "vol1", documentId: "d5"))
        let membership = try context.fetch(descriptor)

        #expect(membership.count == 1)
        #expect(membership.first?.entryKind == .document)
    }

    @Test("RailDistinctCollections: dedupes repeat memberships, drops nil-collection orphans, sorts by name")
    func railDistinctCollectionsDedupesOrphansAndSorts() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let beta = Collection(name: "Berlin")
        let alpha = Collection(name: "Algiers")
        context.insert(beta)
        context.insert(alpha)

        func entry(_ collection: Collection?, order: Int) -> CollectionEntry {
            let e = CollectionEntry(collectionId: collection?.id ?? UUID(),
                                    documentId: "d5", volumeId: "vol1", sortOrder: order)
            e.collection = collection
            context.insert(e)
            return e
        }
        // Two entries into Berlin (the document appears twice → must dedupe to one), one into Algiers,
        // and one orphan whose collection was deleted under `.nullify` (relationship left nil → drop).
        let memberships = [
            entry(beta, order: 0),
            entry(beta, order: 1),
            entry(alpha, order: 2),
            entry(nil, order: 3),
        ]
        try context.save()

        let distinct = ResearchRailView.distinctCollections(from: memberships)

        #expect(distinct.map(\.name) == ["Algiers", "Berlin"])   // deduped + name-sorted, orphan dropped
    }

    // MARK: - HeadnoteDraftCleanup

    @Test("HeadnoteDraftCleanup: deleting an entry removes its isHeadnoteDraft summary; a real summary pointed at by headnoteSummaryId is left intact")
    func headnoteDraftCleanup() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let collection = Collection(name: "Test Collection")
        context.insert(collection)

        // Entry A owns an edited headnote draft.
        let draft = GeneratedSummary(documentId: "d1", volumeId: "vol1",
                                     promptId: UUID(), responseText: "Key takeaway.",
                                     authorship: .userWritten, isHeadnoteDraft: true)
        context.insert(draft)
        let entryA = CollectionEntry(collectionId: collection.id, documentId: "d1",
                                     volumeId: "vol1", sortOrder: 0)
        entryA.collection = collection
        entryA.headnoteSummaryId = draft.id
        context.insert(entryA)

        // Entry B points its headnote at a REAL (non-draft) document summary.
        let realSummary = GeneratedSummary(documentId: "d2", volumeId: "vol1",
                                           promptId: UUID(), responseText: "Doc summary.")
        context.insert(realSummary)
        let entryB = CollectionEntry(collectionId: collection.id, documentId: "d2",
                                     volumeId: "vol1", sortOrder: 1)
        entryB.collection = collection
        entryB.headnoteSummaryId = realSummary.id
        context.insert(entryB)
        try context.save()

        // Deleting entry A removes its draft only.
        GeneratedSummary.deleteHeadnoteDraft(for: entryA, in: context)
        try context.save()
        var all = try context.fetch(FetchDescriptor<GeneratedSummary>())
        #expect(!all.contains { $0.id == draft.id })
        #expect(all.contains { $0.id == realSummary.id })

        // Deleting entry B leaves the real summary intact (the isHeadnoteDraft guard).
        GeneratedSummary.deleteHeadnoteDraft(for: entryB, in: context)
        try context.save()
        all = try context.fetch(FetchDescriptor<GeneratedSummary>())
        #expect(all.contains { $0.id == realSummary.id })
    }

    // MARK: - AddByTagTest

    @Test("AddByTagTest: documents from notes with a given tag map correctly to (documentId, volumeId) pairs")
    func addByTag() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let tag = UserTag(name: "Key Source")
        context.insert(tag)

        let note1 = ResearchNote(documentId: "d1", volumeId: "vol1",
                                 userTagIds: [tag.id])
        let note2 = ResearchNote(documentId: "d2", volumeId: "vol1",
                                 userTagIds: [tag.id])
        let note3 = ResearchNote(documentId: "d9", volumeId: "vol2",
                                 userTagIds: []) // different tag
        context.insert(note1)
        context.insert(note2)
        context.insert(note3)
        try context.save()

        // Simulate the add-by-tag lookup
        let descriptor = FetchDescriptor<ResearchNote>()
        let allNotes = try context.fetch(descriptor)
        let pairs = allNotes
            .filter { $0.userTagIds.contains(tag.id) }
            .map { (documentId: $0.documentId, volumeId: $0.volumeId) }

        #expect(pairs.count == 2)
        let documentIds = Set(pairs.map(\.documentId))
        #expect(documentIds == Set(["d1", "d2"]))
        #expect(!documentIds.contains("d9"))
    }

    // MARK: - SortByDateTest

    @Test("SortByDateTest: sortOrder is reassigned correctly after sorting by volume date")
    func sortByDate() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let collection = Collection(name: "Date Sort Test")
        context.insert(collection)

        let entryA = CollectionEntry(collectionId: collection.id,
                                     documentId: "dA", volumeId: "vol1980",
                                     sortOrder: 0)
        let entryB = CollectionEntry(collectionId: collection.id,
                                     documentId: "dB", volumeId: "vol1960",
                                     sortOrder: 1)
        let entryC = CollectionEntry(collectionId: collection.id,
                                     documentId: "dC", volumeId: "vol1970",
                                     sortOrder: 2)
        entryA.collection = collection
        entryB.collection = collection
        entryC.collection = collection
        context.insert(entryA)
        context.insert(entryB)
        context.insert(entryC)
        try context.save()

        // Simulate a volume date map: vol1960 < vol1970 < vol1980
        let volumeDateMap: [String: String] = [
            "vol1960": "1960-01-01",
            "vol1970": "1970-01-01",
            "vol1980": "1980-01-01",
        ]

        var entries = [entryA, entryB, entryC]
        entries.sort { a, b in
            let aDate = volumeDateMap[a.volumeId] ?? "9999"
            let bDate = volumeDateMap[b.volumeId] ?? "9999"
            return aDate < bDate
        }
        for (i, e) in entries.enumerated() { e.sortOrder = i }

        #expect(entries[0].volumeId == "vol1960")
        #expect(entries[1].volumeId == "vol1970")
        #expect(entries[2].volumeId == "vol1980")
        #expect(entries[0].sortOrder == 0)
        #expect(entries[1].sortOrder == 1)
        #expect(entries[2].sortOrder == 2)
    }

    // MARK: - Sort modes (whole-collection vs within-sections)

    /// Builds a detached document entry with a known key, for the sort-scope fixtures.
    private func makeDoc(_ documentId: String, _ volumeId: String, _ order: Int) -> CollectionEntry {
        let e = CollectionEntry(collectionId: UUID(), documentId: documentId,
                                volumeId: volumeId, sortOrder: order)
        e.entryKind = .document
        return e
    }

    /// Builds a detached heading entry, for the sort-scope fixtures.
    private func makeHeading(_ text: String, _ order: Int) -> CollectionEntry {
        let e = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: order)
        e.entryKind = .heading
        e.text = text
        return e
    }

    @Test("SortScope: withinSections keeps documents inside their heading-delimited section")
    func sortWithinSectionsKeepsDocsUnderHeading() {
        // Fixture: [Heading A, DocB(1962), DocA(1961), Heading B, DocD(1964), DocC(1963)]
        let hA = makeHeading("A", 0)
        let docB = makeDoc("dB", "vol", 1)
        let docA = makeDoc("dA", "vol", 2)
        let hB = makeHeading("B", 3)
        let docD = makeDoc("dD", "vol", 4)
        let docC = makeDoc("dC", "vol", 5)
        let entries = [hA, docB, docA, hB, docD, docC]
        let dates: [String: String] = [
            "vol/dA": "1961-01-01", "vol/dB": "1962-01-01",
            "vol/dC": "1963-01-01", "vol/dD": "1964-01-01",
        ]

        let sectioned = CollectionEntryData.sortedByDate(
            entries, documentDates: dates, manifest: [], withinSections: true)
        // Within-sections: [Heading A, DocA, DocB, Heading B, DocC, DocD] — no doc crosses B.
        #expect(sectioned.map(\.documentId) == ["", "dA", "dB", "", "dC", "dD"])

        let global = CollectionEntryData.sortedByDate(
            entries, documentDates: dates, manifest: [], withinSections: false)
        // Global threads all four docs into one chronology through the fixed headings:
        // slots are [heading, doc, doc, heading, doc, doc] → dA,dB,dC,dD in order.
        #expect(global.map(\.documentId) == ["", "dA", "dB", "", "dC", "dD"])
    }

    @Test("SortScope: global threads docs across a heading; within-sections does not")
    func sortGlobalCrossesHeadingSectionedDoesNot() {
        // Section A holds a LATE doc; section B holds an EARLY doc. Globally the early doc
        // must move into the first doc-slot (section A), crossing heading B; sectioned it
        // stays under B.
        let hA = makeHeading("A", 0)
        let docLate = makeDoc("dLate", "vol", 1)   // 1970
        let hB = makeHeading("B", 2)
        let docEarly = makeDoc("dEarly", "vol", 3) // 1950
        let entries = [hA, docLate, hB, docEarly]
        let dates = ["vol/dLate": "1970-01-01", "vol/dEarly": "1950-01-01"]

        let global = CollectionEntryData.sortedByDate(
            entries, documentDates: dates, manifest: [], withinSections: false)
        // Doc-slots are positions 1 and 3; sorted docs [dEarly, dLate] fill them in order,
        // so the early doc lands in section A — it crossed heading B.
        #expect(global.map(\.documentId) == ["", "dEarly", "", "dLate"])

        let sectioned = CollectionEntryData.sortedByDate(
            entries, documentDates: dates, manifest: [], withinSections: true)
        // Each section has one doc, so nothing moves — the early doc stays under B.
        #expect(sectioned.map(\.documentId) == ["", "dLate", "", "dEarly"])
    }

    @Test("SortScope: with no headings, within-sections is identical to global")
    func sortNoHeadingsDegeneracy() {
        let docB = makeDoc("dB", "vol", 0)
        let docA = makeDoc("dA", "vol", 1)
        let docC = makeDoc("dC", "vol", 2)
        let entries = [docB, docA, docC]
        let dates = ["vol/dA": "1961", "vol/dB": "1962", "vol/dC": "1963"]

        let global = CollectionEntryData.sortedByDate(
            entries, documentDates: dates, manifest: [], withinSections: false)
        let sectioned = CollectionEntryData.sortedByDate(
            entries, documentDates: dates, manifest: [], withinSections: true)
        #expect(global.map(\.documentId) == sectioned.map(\.documentId))
        #expect(sectioned.map(\.documentId) == ["dA", "dB", "dC"])
    }

    @Test("SortScope: a non-document anchor inside a section stays put within that section")
    func sortWithinSectionsProseAnchorStaysPut() {
        // Section: [Heading, Doc(1963), Prose, Doc(1961)] — sorting the two docs must not
        // move the prose block; it anchors in place while the docs sort into their slots.
        let h = makeHeading("H", 0)
        let docLate = makeDoc("dLate", "vol", 1)   // 1963
        let prose = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 2)
        prose.entryKind = .prose
        let docEarly = makeDoc("dEarly", "vol", 3) // 1961
        let entries = [h, docLate, prose, docEarly]
        let dates = ["vol/dLate": "1963", "vol/dEarly": "1961"]

        let sectioned = CollectionEntryData.sortedByDate(
            entries, documentDates: dates, manifest: [], withinSections: true)
        // Kinds unchanged in position; docs sorted into the two doc-slots (early first).
        #expect(sectioned.map(\.entryKind) == [.heading, .document, .prose, .document])
        #expect(sectioned.map(\.documentId) == ["", "dEarly", "", "dLate"])
    }

    @Test("SortScope: the leading run before the first heading sorts among itself")
    func sortWithinSectionsLeadingRunSorts() {
        // [DocB(1962), DocA(1961), Heading, DocD(1964), DocC(1963)] — the pre-heading run
        // sorts internally; the post-heading section sorts internally; neither crosses.
        let docB = makeDoc("dB", "vol", 0)
        let docA = makeDoc("dA", "vol", 1)
        let h = makeHeading("H", 2)
        let docD = makeDoc("dD", "vol", 3)
        let docC = makeDoc("dC", "vol", 4)
        let entries = [docB, docA, h, docD, docC]
        let dates = ["vol/dA": "1961", "vol/dB": "1962", "vol/dC": "1963", "vol/dD": "1964"]

        let sectioned = CollectionEntryData.sortedByDate(
            entries, documentDates: dates, manifest: [], withinSections: true)
        #expect(sectioned.map(\.documentId) == ["dA", "dB", "", "dC", "dD"])
    }

    @Test("SortScope: undated documents still sort last within their own run")
    func sortWithinSectionsUndatedLastPerRun() {
        // Section: [Heading, DocUndated, DocDated(1961)] — the dated doc must sort before
        // the undated one WITHIN the section (undated → "9999" sentinel, last).
        let h = makeHeading("H", 0)
        let docUndated = makeDoc("dUndated", "vol", 1)
        let docDated = makeDoc("dDated", "vol", 2)
        let entries = [h, docUndated, docDated]
        let dates = ["vol/dDated": "1961-01-01"] // dUndated absent → sentinel

        let sectioned = CollectionEntryData.sortedByDate(
            entries, documentDates: dates, manifest: [], withinSections: true)
        #expect(sectioned.map(\.documentId) == ["", "dDated", "dUndated"])
    }

    // MARK: - PDFExportTest

    @Test("PDFExportTest: PDFCollectionExporter writes a non-empty file starting with %PDF")
    func pdfExport() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let collection = Collection(name: "SALT I Negotiations")
        context.insert(collection)
        try context.save()

        let docs: [CollectionExportDocument] = [
            CollectionExportDocument(
                documentId: "d1", volumeId: "frus1969-76v14",
                sortOrder: 0,
                title: "Memorandum of Conversation — Kissinger and Dobrynin",
                date: "1972-05-26",
                bodyText: "The meeting began at 9:00 PM in the Map Room. Kissinger opened by noting that progress on SALT depended on the Soviets accepting the principle of equal aggregates.",
                noteText: "Critical backchannel exchange — compare with formal Delegation records."
            ),
            CollectionExportDocument(
                documentId: "d2", volumeId: "frus1969-76v14",
                sortOrder: 1,
                title: "Telegram From the Embassy in Moscow",
                date: "1972-05-27",
                bodyText: "The Ambassador reported that Soviet counterparts indicated flexibility on the submarine launcher ceiling.",
                noteText: nil
            ),
        ]

        let exporter = PDFCollectionExporter()
        let metadata = CollectionExportMetadata(name: collection.name, note: collection.note)
        let url = try await exporter.export(metadata: metadata, documents: docs)

        #expect(FileManager.default.fileExists(atPath: url.path))
        let data = try Data(contentsOf: url)
        #expect(!data.isEmpty)
        // PDF files start with the %PDF header bytes
        let pdfHeader = Data([0x25, 0x50, 0x44, 0x46]) // "%PDF"
        #expect(data.prefix(4) == pdfHeader)
    }

    // MARK: - HTMLExportTest

    @Test("HTMLExportTest: HTMLCollectionExporter writes a UTF-8 HTML file with collection title and document anchors")
    func htmlExport() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let collection = Collection(name: "Vietnam War Documents",
                                     note: "Key decisions from 1964–1968.")
        context.insert(collection)
        try context.save()

        let docs: [CollectionExportDocument] = [
            CollectionExportDocument(
                documentId: "d10", volumeId: "frus1964-68v04",
                sortOrder: 0,
                title: "Memorandum of Meeting — NSC Principals",
                date: "1964-08-04",
                bodyText: "The President asked for an assessment of Gulf of Tonkin options.",
                noteText: "Compare with McNamara's later recollection in retrospective."
            ),
        ]

        let exporter = HTMLCollectionExporter()
        let metadata = CollectionExportMetadata(name: collection.name, note: collection.note)
        let url = try await exporter.export(metadata: metadata, documents: docs)

        #expect(FileManager.default.fileExists(atPath: url.path))
        let html = try String(contentsOf: url, encoding: .utf8)
        #expect(!html.isEmpty)
        #expect(html.contains("<!DOCTYPE html>"))
        #expect(html.contains("Vietnam War Documents"))
        #expect(html.contains("Key decisions from 1964"))
        #expect(html.contains("Memorandum of Meeting"))
        #expect(html.contains("id=\"doc-"))
    }

    // MARK: - DOCXStructureTest (Phase 3 structure rendering)

    @Test("DOCXStructure: composed section headings and rich prose render into the .docx package")
    func docxStructure() async throws {
        // A fully-bold prose block, stored as RTF the way the native editor would.
        let m = NSMutableAttributedString(string: "Commentary")
        #if canImport(UIKit)
        m.addAttribute(.font, value: UIFont.boldSystemFont(ofSize: 12),
                       range: NSRange(location: 0, length: m.length))
        #elseif canImport(AppKit)
        m.addAttribute(.font, value: NSFontManager.shared.convert(.systemFont(ofSize: 12), toHaveTrait: .boldFontMask),
                       range: NSRange(location: 0, length: m.length))
        #endif
        let rtf = try m.data(from: NSRange(location: 0, length: m.length),
                             documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])

        let doc = CollectionExportDocument(
            documentId: "d1", volumeId: "v1", sortOrder: 2,
            title: "A Memorandum", bodyText: "Body text here.")
        let items: [CollectionExportItem] = [.heading("Chapter One", level: 1),
                                             .prose(CollectionProse.paragraphs(fromRTF: rtf)), .document(doc)]

        let url = try await DocxCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Structured", note: nil), items: items)
        let data = try Data(contentsOf: url)
        #expect(!data.isEmpty)

        // The stored-mode ZIP keeps document.xml / styles.xml uncompressed, so the emitted
        // XML appears verbatim in the archive bytes.
        func contains(_ s: String) -> Bool { data.range(of: Data(s.utf8)) != nil }
        #expect(contains("SectionHeading"))   // section-heading style defined + referenced
        #expect(contains("Chapter One"))       // authored heading text present
        #expect(contains("Commentary"))        // prose text present
        #expect(contains("A Memorandum"))      // document heading present
    }

    // MARK: - PDFStructureTest (Phase 3 structure rendering)

    @Test("PDFStructure: a composed collection with headings and long prose writes a valid %PDF")
    func pdfStructure() async throws {
        // A long prose block to exercise the multi-page structural flow.
        let longText = String(repeating: "This is an editorial paragraph exercising the prose flow. ", count: 200)
        let rtf = try NSAttributedString(string: longText)
            .data(from: NSRange(location: 0, length: longText.count),
                  documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])

        let d1 = CollectionExportDocument(documentId: "d1", volumeId: "v1", sortOrder: 1,
                                          title: "First Memo", bodyText: "Alpha.")
        let d2 = CollectionExportDocument(documentId: "d2", volumeId: "v1", sortOrder: 3,
                                          title: "Second Memo", bodyText: "Beta.")
        let items: [CollectionExportItem] = [
            .heading("Part I", level: 1), .prose(CollectionProse.paragraphs(fromRTF: rtf)), .document(d1),
            .heading("Part II", level: 1), .document(d2),
        ]

        let url = try await PDFCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Structured PDF", note: nil), items: items)
        let data = try Data(contentsOf: url)
        #expect(!data.isEmpty)
        #expect(data.prefix(4) == Data([0x25, 0x50, 0x44, 0x46])) // "%PDF"
    }

    // MARK: - LegacyProseExportTest (data-loss guard)

    @Test("LegacyProseExport: a Phase 3b JSON prose payload still appears in HTML, DOCX, and PDF exports")
    func exportsRecoverLegacyProse() async throws {
        // A raw legacy blob reaching the decoder (e.g. synced from a Phase 3b
        // device, or carried by a pre-fix .fruscollection file) must render its text —
        // before the fix, all three exporters silently omitted the block. The resolver
        // decodes it when it builds the item, as here.
        let blob = try JSONEncoder().encode(AttributedString("Irreplaceable editorial commentary."))
        let doc = CollectionExportDocument(documentId: "d1", volumeId: "v1", sortOrder: 1,
                                           title: "A Memo", bodyText: "Body.")
        let items: [CollectionExportItem] = [.heading("Part I", level: 1),
                                             .prose(CollectionProse.paragraphs(fromRTF: blob)), .document(doc)]
        let metadata = CollectionExportMetadata(name: "Legacy Prose", note: nil)

        let htmlURL = try await HTMLCollectionExporter().export(metadata: metadata, items: items)
        let html = try String(contentsOf: htmlURL, encoding: .utf8)
        #expect(html.contains("Irreplaceable editorial commentary."))

        // The stored-mode ZIP keeps document.xml uncompressed, so the prose text (in an
        // otherwise-valid package) appears verbatim in the archive bytes.
        let docxURL = try await DocxCollectionExporter().export(metadata: metadata, items: items)
        let docxData = try Data(contentsOf: docxURL)
        #expect(docxData.range(of: Data("Irreplaceable editorial commentary.".utf8)) != nil)

        // PDF content streams aren't byte-searchable; drawing the recovered prose without
        // error into a valid %PDF is the meaningful assertion here (span recovery itself is
        // covered by collectionProseLegacyFallback).
        let pdfURL = try await PDFCollectionExporter().export(metadata: metadata, items: items)
        let pdfData = try Data(contentsOf: pdfURL)
        #expect(pdfData.prefix(4) == Data([0x25, 0x50, 0x44, 0x46])) // "%PDF"
    }

    // MARK: - BibTeXExportTest (Phase 4 / D7)

    @Test("BibTeXExport: emits @incollection records with citation keys; research notes honor includeNotes")
    func bibtexExport() async throws {
        let item = ZoteroJSONExporter.Item(
            itemType: "bookSection",
            title: "Memorandum of Conversation",
            creators: [ZoteroJSONExporter.Creator(creatorType: "editor", name: "Louis J. Smith")],
            bookTitle: "Foreign Relations of the United States, 1969–1976, Volume I",
            date: "1972",
            publisher: "Government Printing Office",
            place: "Washington, D.C.",
            url: "https://history.state.gov/historicaldocuments/frus1969-76v01/d1",
            // A `%` in a tag (BibTeX comment char) must survive as `\%`; braces in a note
            // must be neutralized so they can't unbalance the field.
            tags: [ZoteroJSONExporter.Tag(tag: "100% verified")],
            notes: [ZoteroJSONExporter.Note(note: "Compare with {the} Delegation records.")]
        )
        let doc = CollectionExportDocument(
            documentId: "d1", volumeId: "frus1969-76v01", sortOrder: 0,
            title: "t", bodyText: "", zoteroItem: item)
        let metadata = CollectionExportMetadata(name: "SALT", note: nil)

        // includeNotes == true (default): research note travels as `annote`.
        let onURL = try await BibTeXCollectionExporter().export(metadata: metadata, documents: [doc])
        let onText = try String(contentsOf: onURL, encoding: .utf8)
        #expect(onText.contains("@incollection{frus1969-76v01_d1,"))
        #expect(onText.contains("title     = {Memorandum of Conversation}"))
        #expect(onText.contains("keywords  = {100\\% verified}"))   // `%` stays escaped, not bare
        #expect(onText.contains("annote"))
        #expect(onText.contains("Compare with (the) Delegation records."))  // braces neutralized
        #expect(!onText.contains("{the}"))

        // includeNotes == false: notes stripped, tags kept.
        var noNotes = CollectionExportOptions()
        noNotes.includeNotes = false
        let offURL = try await BibTeXCollectionExporter().export(
            metadata: metadata, documents: [doc], options: noNotes)
        let offText = try String(contentsOf: offURL, encoding: .utf8)
        #expect(!offText.contains("annote"))
        #expect(offText.contains("keywords  = {100\\% verified}"))  // tags still kept
    }

    // MARK: - SmartCollectionSnapshotTest (Phase 4 / D8)

    @Test("SmartCollectionSnapshot: materializes results into a new static collection, non-destructively")
    func smartSnapshot() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let projectId = UUID()
        let smart = Collection(name: "Cuba 1962", projectIds: [projectId])
        smart.savedSearchId = UUID()
        smart.defaultBodyDepth = "summaryOnly"
        smart.tocStyle = "headerAndDateline"
        context.insert(smart)
        try context.save()

        let results: [SmartCollectionSnapshot.DocumentRef] = [
            (documentId: "d1", volumeId: "frus1961-63v11"),
            (documentId: "d2", volumeId: "frus1961-63v11"),
        ]
        let snap = SmartCollectionSnapshot.create(from: smart, results: results, into: context)
        try context.save()

        // The snapshot is a static, editable collection with copied composition.
        #expect(snap.savedSearchId == nil)
        #expect(snap.id != smart.id)
        #expect(snap.name.contains("Cuba 1962"))
        #expect(snap.name.contains("Snapshot"))
        #expect(snap.defaultBodyDepth == "summaryOnly")
        #expect(snap.tocStyle == "headerAndDateline")
        #expect(snap.projectIds == [projectId])

        let entries = (snap.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        #expect(entries.count == 2)
        #expect(entries.allSatisfy { $0.entryKind == .document })
        #expect(entries.map(\.documentId) == ["d1", "d2"])
        #expect(entries.map(\.sortOrder) == [0, 1])

        // Non-destructive: the original smart collection is untouched.
        #expect(smart.savedSearchId != nil)
        #expect((smart.documentEntries ?? []).isEmpty)
    }

    // MARK: - NativeCollectionFormatTests (Phase 4 / D9 core)

    /// Builds a source collection with a heading (section depth), a document (+ a linked note),
    /// and a rich-text prose block. Returns the collection and the note it created.
    @discardableResult
    private func makeNativeSourceCollection(in context: ModelContext) throws -> (Collection, ResearchNote) {
        let coll = Collection(name: "Berlin Crisis", note: "Key cables.")
        coll.defaultBodyDepth = "summaryOnly"
        coll.footnoteStyle = "sourceNoteOnly"
        coll.tocStyle = "headerAndDateline"
        coll.applyHighlights = true
        coll.includeNotes = true
        coll.includeWordCloud = true
        context.insert(coll)

        let note = ResearchNote(documentId: "d1", volumeId: "frus1961-63v14",
                                bodyText: "Compare with the Clay telegrams.")
        context.insert(note)

        let heading = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        heading.entryKind = .heading
        heading.text = "Opening Moves"
        heading.bodyDepthOverride = "index"
        heading.collection = coll

        let docEntry = CollectionEntry(collectionId: coll.id, documentId: "d1",
                                       volumeId: "frus1961-63v14", sortOrder: 1)
        docEntry.bodyDepthOverride = "full"
        docEntry.selectedNoteIds = [note.id]
        docEntry.collection = coll

        let prose = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 2)
        prose.entryKind = .prose
        let m = NSMutableAttributedString(string: "Editorial note.")
        #if canImport(UIKit)
        m.addAttribute(.font, value: UIFont.boldSystemFont(ofSize: 12), range: NSRange(location: 0, length: 4))
        #elseif canImport(AppKit)
        m.addAttribute(.font, value: NSFontManager.shared.convert(.systemFont(ofSize: 12), toHaveTrait: .boldFontMask),
                       range: NSRange(location: 0, length: 4))
        #endif
        prose.text = m.string
        prose.richText = try m.data(from: NSRange(location: 0, length: m.length),
                                    documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
        prose.collection = coll

        context.insert(heading); context.insert(docEntry); context.insert(prose)
        try context.save()
        return (coll, note)
    }

    /// Resolves a document entry's linked note bodies from a context (mirrors the app's export path).
    private func noteTextResolver(_ context: ModelContext) -> (CollectionEntry) -> [String] {
        let all = (try? context.fetch(FetchDescriptor<ResearchNote>())) ?? []
        return { entry in
            entry.selectedNoteIds.compactMap { id in all.first { $0.id == id }?.bodyText }
        }
    }

    @Test("NativeFormat: composition, structure, prose, and opt-in notes round-trip onto a fresh store")
    func nativeRoundTrip() throws {
        let source = try ModelContainer.makeTestContainer()
        let sourceCtx = ModelContext(source)
        let (coll, _) = try makeNativeSourceCollection(in: sourceCtx)

        let file = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: true, resolveNoteTexts: noteTextResolver(sourceCtx))
        let data = try NativeCollectionSerializer.encode(file)
        #expect(!data.isEmpty)

        // Import into a *fresh* store (simulating another device).
        let dest = try ModelContainer.makeTestContainer()
        let destCtx = ModelContext(dest)
        let decoded = try NativeCollectionSerializer.decode(data)
        let imported = NativeCollectionSerializer.apply(decoded, into: destCtx)
        try destCtx.save()

        // Metadata + composition.
        #expect(imported.name == "Berlin Crisis")
        #expect(imported.note == "Key cables.")
        #expect(imported.defaultBodyDepth == "summaryOnly")
        #expect(imported.footnoteStyle == "sourceNoteOnly")
        #expect(imported.tocStyle == "headerAndDateline")
        #expect(imported.applyHighlights == true)
        #expect(imported.includeWordCloud == true)
        #expect(imported.id != coll.id)            // fresh identity
        #expect(imported.projectIds.isEmpty)       // device-local, dropped

        // Structure, in order.
        let entries = (imported.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        #expect(entries.count == 3)
        #expect(entries[0].entryKind == .heading)
        #expect(entries[0].text == "Opening Moves")
        #expect(entries[0].bodyDepthOverride == "index")     // section depth survives
        #expect(entries[1].entryKind == .document)
        #expect(entries[1].documentId == "d1")
        #expect(entries[1].volumeId == "frus1961-63v14")
        #expect(entries[1].bodyDepthOverride == "full")
        #expect(entries[2].entryKind == .prose)

        // Prose rich text survives and stays introspectable.
        let back = try NSAttributedString(data: #require(entries[2].richText),
                                          options: [.documentType: NSAttributedString.DocumentType.rtf],
                                          documentAttributes: nil)
        #expect(back.string == "Editorial note.")

        // Opt-in note travelled: a new ResearchNote with the same text, linked to the doc entry.
        let importedNotes = try destCtx.fetch(FetchDescriptor<ResearchNote>())
        #expect(importedNotes.contains { $0.bodyText == "Compare with the Clay telegrams." })
        #expect(entries[1].selectedNoteIds.count == 1)
    }

    @Test("NativeFormat: notes off (D9a default) omits note text and creates no ResearchNote on import")
    func nativeNotesOptOut() throws {
        let source = try ModelContainer.makeTestContainer()
        let sourceCtx = ModelContext(source)
        let (coll, _) = try makeNativeSourceCollection(in: sourceCtx)

        // includeNotes == false: the resolver would return text, but it must not be called/emitted.
        let file = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: false, resolveNoteTexts: { _ in ["SHOULD NOT APPEAR"] })
        let data = try NativeCollectionSerializer.encode(file)
        let json = String(decoding: data, as: UTF8.self)
        #expect(!json.contains("SHOULD NOT APPEAR"))
        #expect(!json.contains("Compare with the Clay telegrams."))

        let dest = try ModelContainer.makeTestContainer()
        let destCtx = ModelContext(dest)
        let imported = NativeCollectionSerializer.apply(try NativeCollectionSerializer.decode(data), into: destCtx)
        try destCtx.save()
        #expect((try destCtx.fetch(FetchDescriptor<ResearchNote>())).isEmpty)   // no notes created
        let docEntry = (imported.documentEntries ?? []).first { $0.entryKind == .document }
        #expect(docEntry?.selectedNoteIds.isEmpty == true)
    }

    /// M2 (D5): `selectedNoteIds` is device-local and must never be serialized into a
    /// `.fruscollection` file (mirroring `selectedHighlightIds`) — a recipient lacks the
    /// referenced notes. Only the *resolved* note texts travel (in the `notes` array),
    /// and only when notes are opted in. The exported JSON must not contain the note id.
    @Test("M2 D5: selectedNoteIds note ids are never serialized into the .fruscollection file")
    func nativeSelectedNoteIdsNotSerialized() throws {
        let source = try ModelContainer.makeTestContainer()
        let sourceCtx = ModelContext(source)
        let (coll, note) = try makeNativeSourceCollection(in: sourceCtx)   // doc entry links note

        // Notes OPTED IN: the note *text* travels, but the id must not.
        let file = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: true, resolveNoteTexts: noteTextResolver(sourceCtx))
        let json = String(decoding: try NativeCollectionSerializer.encode(file), as: UTF8.self)

        #expect(json.contains("Compare with the Clay telegrams."))   // resolved text travels
        #expect(!json.contains(note.id.uuidString))                  // the id does not
        #expect(!json.lowercased().contains("selectednoteids"))      // no such key in the schema
    }

    @Test("Sync guard: unknown entry kinds read as .unrecognized, are never persisted, and are skipped by native export/import")
    func unrecognizedKindGuard() throws {
        let container = try ModelContainer.makeTestContainer()
        let ctx = ModelContext(container)
        let coll = Collection(name: "Future")
        ctx.insert(coll)
        let entry = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        entry.collection = coll
        // A kind raw value written by a hypothetical newer build ("excerpt" became real
        // in Authoring Phase 5, so the stand-in future kind is now "hologram").
        entry.kind = "hologram"
        ctx.insert(entry)

        // Accessor: unknown raw values surface as .unrecognized, not as a junk .document.
        #expect(entry.entryKind == .unrecognized)

        // Setter: the fallback is never persisted — the newer build's raw value survives.
        entry.entryKind = .unrecognized
        #expect(entry.kind == "hologram")

        // Native export omits the entry this build can't represent.
        let file = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        #expect(file.entries.isEmpty)

        // Native import skips a file entry with an unknown kind instead of misdecoding it.
        let futureEntry = FRUSCollectionFile.Entry(
            kind: "hologram", documentId: "d1", volumeId: "frus1961-63v14",
            bodyDepthOverride: nil, text: nil, richText: nil, notes: nil)
        let fileWithFuture = FRUSCollectionFile(
            format: NativeCollectionSerializer.formatIdentifier, formatVersion: 1,
            name: "Future", note: nil, composition: file.composition, entries: [futureEntry])
        let dest = try ModelContainer.makeTestContainer()
        let destCtx = ModelContext(dest)
        let imported = NativeCollectionSerializer.apply(fileWithFuture, into: destCtx)
        try destCtx.save()
        #expect((imported.documentEntries ?? []).isEmpty)
    }

    @Test("NativeFormat: importCollection reads a file from disk, decodes, and reconstructs it")
    func nativeImportFromFile() throws {
        let source = try ModelContainer.makeTestContainer()
        let sourceCtx = ModelContext(source)
        let (coll, _) = try makeNativeSourceCollection(in: sourceCtx)

        let file = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        let data = try NativeCollectionSerializer.encode(file)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("import-test.\(NativeCollectionSerializer.fileExtension)")
        try data.write(to: url, options: .atomic)
        defer { try? FileManager.default.removeItem(at: url) }

        let dest = try ModelContainer.makeTestContainer()
        let destCtx = ModelContext(dest)
        let imported = try NativeCollectionSerializer.importCollection(from: url, into: destCtx)
        try destCtx.save()

        #expect(imported.name == "Berlin Crisis")
        #expect((imported.documentEntries ?? []).count == 3)
        #expect(imported.id != coll.id)

        // A non-collection file surfaces a NativeCollectionError, not a crash.
        let junkURL = FileManager.default.temporaryDirectory.appendingPathComponent("junk.txt")
        try Data("not a collection".utf8).write(to: junkURL, options: .atomic)
        defer { try? FileManager.default.removeItem(at: junkURL) }
        #expect(throws: (any Error).self) {
            try NativeCollectionSerializer.importCollection(from: junkURL, into: destCtx)
        }
    }

    @Test("ExportFormat: native format has no CollectionExporter and the .fruscollection extension")
    func nativeExportFormatWiring() {
        #expect(ExportFormat.fruscollection.makeExporter() == nil)   // handled by the serializer path
        #expect(ExportFormat.fruscollection.fileExtension == "fruscollection")
        #expect(ExportFormat.pdf.makeExporter() != nil)              // rendered formats still make one
        #expect(ExportFormat.bibtex.makeExporter() != nil)
        #expect(ExportFormat.allCases.contains(.fruscollection))
    }

    @Test("NativeFormat: decode rejects a non-collection JSON file and a future-version file")
    func nativeDecodeGuards() throws {
        // Wrong format discriminator.
        let notOurs = Data(#"{"format":"other","formatVersion":1,"name":"x","composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation","applyHighlights":false,"includeNotes":true,"includeWordCloud":false},"entries":[]}"#.utf8)
        #expect(throws: NativeCollectionError.self) { try NativeCollectionSerializer.decode(notOurs) }

        // Future format version.
        let future = Data(#"{"format":"fruscollection","formatVersion":9999,"name":"x","composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation","applyHighlights":false,"includeNotes":true,"includeWordCloud":false},"entries":[]}"#.utf8)
        #expect(throws: NativeCollectionError.self) { try NativeCollectionSerializer.decode(future) }
    }

    // MARK: - CollectionContentResolverTests (Authoring Phase 2a)

    /// Short label for an export item's kind, for order assertions.
    private func kindLabel(_ item: CollectionExportItem) -> String {
        switch item {
        case .heading:   return "heading"
        case .prose:     return "prose"
        case .excerpt:   return "excerpt"
        case .generated: return "generated"
        case .document:  return "document"
        }
    }

    /// The `.document` payload of an item, or `nil`.
    private func docPayload(_ item: CollectionExportItem) -> CollectionExportDocument? {
        if case .document(let doc) = item { return doc }
        return nil
    }

    @Test("Resolver golden fixture: kinds, order, depth cascade, note links, and citation fallbacks match the pre-extraction resolveItems behavior")
    @MainActor
    func resolverGoldenFixture() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()   // no downloadManager/pipeline: volumes resolve citation-only

        let coll = Collection(name: "Golden")
        coll.defaultBodyDepth = "full"
        context.insert(coll)

        let selNote = ResearchNote(documentId: "d2", volumeId: "goldenvol", bodyText: "Selected note.")
        let legNote = ResearchNote(documentId: "d3", volumeId: "goldenvol", bodyText: "Legacy note.")
        context.insert(selNote)
        context.insert(legNote)

        // Part I sets a section body-depth override; Part II clears it.
        let h1 = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        h1.entryKind = .heading
        h1.text = "Part I"
        h1.bodyDepthOverride = "index"

        let d1 = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "goldenvol", sortOrder: 1)

        let prose = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 2)
        prose.entryKind = .prose
        prose.text = "Editorial context."

        let d2 = CollectionEntry(collectionId: coll.id, documentId: "d2", volumeId: "goldenvol", sortOrder: 3)
        d2.bodyDepthOverride = "full"          // entry override beats the section override
        d2.selectedNoteIds = [selNote.id]

        let h2 = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 4)
        h2.entryKind = .heading
        h2.text = "Part II"

        let d3 = CollectionEntry(collectionId: coll.id, documentId: "d3", volumeId: "goldenvol",
                                 sortOrder: 5, researchNoteId: legNote.id)

        let future = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 6)
        future.kind = "hologram"               // unrecognized kind from a newer build — skipped

        let malformed = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 7)
        // kind stays "document" with empty ids — skipped defensively

        let all = [h1, d1, prose, d2, h2, d3, future, malformed]
        for entry in all { context.insert(entry) }
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        // Entries passed shuffled to prove the resolver orders by sortOrder.
        let items = try await resolver.resolve(
            collection: coll,
            entries: [d2, h1, d3, prose, h2, d1, future, malformed],
            allNotes: [selNote, legNote],
            purpose: .export)

        // Kinds and order — unrecognized and malformed entries are dropped.
        #expect(items.map(kindLabel) == ["heading", "document", "prose", "document", "heading", "document"])

        // Heading texts pass through.
        if case .heading(let t1, let l1) = items[0] {
            #expect(t1 == "Part I")
            #expect(l1 == 1)   // Phase 4: flat headings resolve to level 1
        } else { Issue.record("items[0] should be a heading") }
        if case .heading(let t2, let l2) = items[4] {
            #expect(t2 == "Part II")
            #expect(l2 == 1)
        } else { Issue.record("items[4] should be a heading") }

        // Prose round-trips through the RTF pipeline: the item carries the spans decoded from it.
        if case .prose(let paragraphs) = items[2] {
            #expect(paragraphs.map { $0.map(\.text).joined() } == ["Editorial context."])
        } else {
            Issue.record("items[2] should be prose")
        }

        // Documents: depth cascade + note links + citation-only fallbacks (no volume XML).
        let docs = items.documents
        try #require(docs.count == 3)

        #expect(docs[0].documentId == "d1")
        #expect(docs[0].bodyDepth == .index)                 // section override from Part I
        #expect(docs[0].citation == "goldenvol/d1")          // manifest-less fallback
        #expect(docs[0].title == "goldenvol — d1")
        #expect(docs[0].historyStateGovURL == "https://history.state.gov/historicaldocuments/goldenvol/d1")
        #expect(docs[0].bodyText.isEmpty)
        #expect(docs[0].renderModel == nil)
        #expect(docs[0].noteTexts.isEmpty)
        #expect(docs[0].highlights.isEmpty)
        #expect(docs[0].sourceNoteText == nil)
        #expect(docs[0].zoteroItem == nil)                   // no manifest volume metadata
        #expect(docs[0].date == nil)
        #expect(docs[0].sortOrder == 1)

        #expect(docs[1].documentId == "d2")
        #expect(docs[1].bodyDepth == .full)                  // entry override wins over section
        #expect(docs[1].noteTexts == ["Selected note."])     // selectedNoteIds path

        #expect(docs[2].documentId == "d3")
        #expect(docs[2].bodyDepth == .full)                  // Part II reset the section override
        #expect(docs[2].noteTexts == ["Legacy note."])       // legacy researchNoteId path
    }

    // MARK: - Collections Manager M2 (D5: notes default = all)

    /// D5: an untouched document entry (empty `selectedNoteIds`, no legacy link) now
    /// resolves to **all** of the document's notes — mirroring `selectedHighlightIds`.
    /// Deselecting one (an explicit partial selection) narrows the export to the rest,
    /// and the legacy single-note link is still honored for un-migrated entries.
    @Test("M2 D5: empty selectedNoteIds resolves to all doc notes; partial narrows; legacy link honored")
    @MainActor
    func notesEmptyMeansAll() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()   // citation-only resolution (no manifest/XML)

        let coll = Collection(name: "Notes M2")
        coll.defaultBodyDepth = "full"
        context.insert(coll)

        // Three notes on d1, one on d2 (the legacy-link document).
        let n1 = ResearchNote(documentId: "d1", volumeId: "m2vol", bodyText: "Note one.")
        let n2 = ResearchNote(documentId: "d1", volumeId: "m2vol", bodyText: "Note two.")
        let n3 = ResearchNote(documentId: "d1", volumeId: "m2vol", bodyText: "Note three.")
        let legacy = ResearchNote(documentId: "d2", volumeId: "m2vol", bodyText: "Legacy note.")
        for n in [n1, n2, n3, legacy] { context.insert(n) }

        // Untouched entry on d1 — empty selection, no legacy link (D5 = all).
        let dAll = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "m2vol", sortOrder: 0)
        dAll.collection = coll
        // Partial-selection entry on d1 — two of the three notes chosen.
        let dPartial = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "m2vol", sortOrder: 1)
        dPartial.selectedNoteIds = [n1.id, n3.id]
        dPartial.collection = coll
        // Legacy single-note link on d2.
        let dLegacy = CollectionEntry(collectionId: coll.id, documentId: "d2", volumeId: "m2vol",
                                      sortOrder: 2, researchNoteId: legacy.id)
        dLegacy.collection = coll

        for e in [dAll, dPartial, dLegacy] { context.insert(e) }
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let items = try await resolver.resolve(
            collection: coll,
            entries: [dAll, dPartial, dLegacy],
            allNotes: [n1, n2, n3, legacy],
            purpose: .export)
        let docs = items.documents
        try #require(docs.count == 3)

        // Untouched entry (empty = all): every note on d1 travels.
        #expect(Set(docs[0].noteTexts) == ["Note one.", "Note two.", "Note three."])
        // Partial selection: only the two chosen notes.
        #expect(Set(docs[1].noteTexts) == ["Note one.", "Note three."])
        // Legacy researchNoteId path still resolves the single linked note.
        #expect(docs[2].noteTexts == ["Legacy note."])
    }

    /// The inspector's uncheck-last convention (D5, mirroring `setHighlightIncluded`):
    /// deselecting the final note collapses `selectedNoteIds` to empty **and** turns the
    /// notes gate off — since empty means "all", "none" must be the override-off flag.
    /// Verified through the resolver: with the gate off, no notes export even though the
    /// document has notes and the collection default includes them.
    @Test("M2 D5: uncheck-last (selectedNoteIds empty + includeNotesOverride false) exports no notes")
    @MainActor
    func notesUncheckLastGatesOff() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let coll = Collection(name: "Gate")
        coll.defaultBodyDepth = "full"
        coll.includeNotes = true                 // collection default: notes on
        context.insert(coll)

        let n = ResearchNote(documentId: "d1", volumeId: "gatevol", bodyText: "Only note.")
        context.insert(n)

        // The uncheck-last end state: empty selection + gate explicitly off.
        let gated = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "gatevol", sortOrder: 0)
        gated.selectedNoteIds = []
        gated.includeNotesOverride = false
        gated.collection = coll
        context.insert(gated)
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let items = try await resolver.resolve(
            collection: coll, entries: [gated], allNotes: [n], purpose: .export)
        let docs = items.documents
        try #require(docs.count == 1)
        // The renderers read `includeNotesOverride ?? options.includeNotes` as the
        // whether-gate; the uncheck-last convention set the override to false, so no
        // notes render for this entry even though the collection default includes them.
        #expect(docs[0].includeNotesOverride == false)
    }

    /// D5 empty=all must hold on the native `.fruscollection` export too, not just the
    /// rendered formats: an untouched entry (empty `selectedNoteIds`, no legacy link) whose
    /// notes are opted into the shared file must carry **all** of the document's notes in
    /// the `notes` array — matching what the resolver produces for PDF/HTML/DOCX. This pins
    /// the closure in `CollectionExportSheet.runNativeExport`, which is the sole production
    /// caller of `NativeCollectionSerializer.makeFile`, so the two paths cannot drift.
    @Test("M2 D5: native .fruscollection export carries all doc notes for an untouched entry (empty = all)")
    func nativeEmptyNotesMeansAll() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let coll = Collection(name: "Native Notes")
        coll.includeNotes = true
        context.insert(coll)

        // Two notes on d1 (the untouched entry) + one on d2 (a partial-selection entry).
        let a = ResearchNote(documentId: "d1", volumeId: "nvol", bodyText: "Alpha note.")
        let b = ResearchNote(documentId: "d1", volumeId: "nvol", bodyText: "Beta note.")
        let c = ResearchNote(documentId: "d2", volumeId: "nvol", bodyText: "Gamma note.")
        let unrelated = ResearchNote(documentId: "d9", volumeId: "othervol", bodyText: "Unrelated note.")
        for n in [a, b, c, unrelated] { context.insert(n) }

        // Untouched entry: empty selection, no legacy link → D5 all.
        let untouched = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "nvol", sortOrder: 0)
        untouched.collection = coll
        // Partial-selection entry on d2: only Gamma explicitly chosen.
        let partial = CollectionEntry(collectionId: coll.id, documentId: "d2", volumeId: "nvol", sortOrder: 1)
        partial.selectedNoteIds = [c.id]
        partial.collection = coll
        for e in [untouched, partial] { context.insert(e) }
        try context.save()

        // Mirrors the production closure in CollectionExportSheet.runNativeExport (D5).
        let allNotes = [a, b, c, unrelated]
        let resolveNoteTexts: (CollectionEntry) -> [String] = { entry in
            if !entry.selectedNoteIds.isEmpty {
                return entry.selectedNoteIds.compactMap { id in
                    allNotes.first { $0.id == id }?.bodyText
                }.filter { !$0.isEmpty }
            }
            if let legacyId = entry.researchNoteId,
               let legacy = allNotes.first(where: { $0.id == legacyId }) {
                return legacy.bodyText.isEmpty ? [] : [legacy.bodyText]
            }
            return allNotes
                .filter { $0.documentId == entry.documentId && $0.volumeId == entry.volumeId }
                .map(\.bodyText)
                .filter { !$0.isEmpty }
        }

        let file = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: true, resolveNoteTexts: resolveNoteTexts)
        let docEntries = file.entries.filter { $0.kind == CollectionEntryKind.document.rawValue }
        try #require(docEntries.count == 2)

        // Untouched d1 entry: both of its notes travel; the unrelated-doc note does not.
        #expect(Set(docEntries[0].notes ?? []) == ["Alpha note.", "Beta note."])
        // Partial d2 entry: only the explicitly chosen note.
        #expect(docEntries[1].notes == ["Gamma note."])
    }

    @Test("Unified smart path: smart documents now carry collection-level composition (notes, highlights, body depth)")
    @MainActor
    func smartPathHonorsCollectionComposition() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let coll = Collection(name: "Smart")
        coll.defaultBodyDepth = "full"
        coll.applyHighlights = true
        context.insert(coll)

        let note = ResearchNote(documentId: "d7", volumeId: "smartvol", bodyText: "Smart doc note.")
        context.insert(note)
        let hl = DocumentHighlight(volumeId: "smartvol", documentId: "d7",
                                   startOffset: 0, endOffset: 4,
                                   colorTag: "green", renderingVersion: "v")
        context.insert(hl)
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let refs = [CollectionContentResolver.SmartDocumentRef(documentId: "d7", volumeId: "smartvol", sortOrder: 0)]
        let items = await resolver.resolveSmartItems(refs, collection: coll, allNotes: [note])

        try #require(items.count == 1)
        let doc = try #require(docPayload(items[0]))
        // Pre-unification, the smart clone dropped all of these.
        #expect(doc.noteTexts == ["Smart doc note."])        // includeNotes composition honored
        #expect(doc.highlights.count == 1)                   // applyHighlights honored
        #expect(doc.highlights.first?.color == .green)
        #expect(doc.bodyDepth == .full)                      // collection default (no overrides exist)
        #expect(doc.summaryText == nil)
        // Phase 5 overrides: synthetic smart entries carry none — smart collections
        // keep collection-level behavior by construction.
        #expect(doc.applyHighlightsOverride == nil)
        #expect(doc.includeNotesOverride == nil)
        #expect(doc.includeFootnotesOverride == nil)
        #expect(doc.summaryPromptIdOverride == nil)
        #expect(doc.relatedDocumentCitations.isEmpty)

        // The collection default body depth flows through — including .summaryOnly —
        // without any generation happening in the core pipeline.
        coll.defaultBodyDepth = "summaryOnly"
        let summaryItems = await resolver.resolveSmartItems(refs, collection: coll, allNotes: [note])
        let summaryDoc = try #require(docPayload(summaryItems[0]))
        #expect(summaryDoc.bodyDepth == .summaryOnly)
        #expect(summaryDoc.summaryText == nil)
    }

    @Test("Preview purpose: never generates summaries — stored summaries attach, missing ones stay nil; export still requires a prompt")
    @MainActor
    func previewNeverGeneratesSummaries() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let coll = Collection(name: "Preview")
        coll.defaultBodyDepth = "summaryOnly"
        context.insert(coll)
        let entry = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "prevvol", sortOrder: 0)
        context.insert(entry)
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        // Apple Intelligence as able to write, so the unstored summary below reaches the missing service. Since #2018
        // a device that cannot write one says so first (`CollectionSummaryExportTests`), and a simulator's answer is
        // its Mac's.
        resolver.appleIntelligence = { .available }

        // No prompt configured: preview succeeds with a nil summary…
        let noPrompt = try await resolver.resolve(collection: coll, entries: [entry],
                                                  allNotes: [], purpose: .preview)
        let noPromptDoc = try #require(docPayload(noPrompt[0]))
        #expect(noPromptDoc.bodyDepth == .summaryOnly)
        #expect(noPromptDoc.summaryText == nil)
        // …while export fails exactly as before the extraction.
        await #expect(throws: CollectionResolveError.self) {
            _ = try await resolver.resolve(collection: coll, entries: [entry],
                                           allNotes: [], purpose: .export)
        }

        // Prompt configured but nothing stored: preview keeps the nil summary (placeholder
        // territory); export attempts generation and fails (no AI service in tests).
        let promptId = UUID()
        coll.summaryPromptId = promptId
        let unstored = try await resolver.resolve(collection: coll, entries: [entry],
                                                  allNotes: [], purpose: .preview)
        #expect(try #require(docPayload(unstored[0])).summaryText == nil)
        await #expect(throws: ExportError.self) {
            _ = try await resolver.resolve(collection: coll, entries: [entry],
                                           allNotes: [], purpose: .export)
        }

        // A stored summary for the prompt attaches in preview — still no generation.
        let stored = GeneratedSummary(documentId: "d1", volumeId: "prevvol",
                                      promptId: promptId, responseText: "Stored summary.")
        context.insert(stored)
        try context.save()
        let withStored = try await resolver.resolve(collection: coll, entries: [entry],
                                                    allNotes: [], purpose: .preview)
        #expect(try #require(docPayload(withStored[0])).summaryText == "Stored summary.")
    }

    @Test("Preview purpose: never prepares (downloads) volumes; export does")
    @MainActor
    func previewNeverPreparesVolumes() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let coll = Collection(name: "Gate")
        context.insert(coll)
        let entry = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "gatevol", sortOrder: 0)
        context.insert(entry)
        try context.save()

        // Observe the purpose gating through the overridable preparation seam.
        let spy = PrepareVolumesSpyResolver(appState: appState, modelContext: context)
        _ = try await spy.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .preview)
        #expect(spy.preparedVolumeIdSets.isEmpty, ".preview must never prepare volumes")
        _ = try await spy.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .export)
        #expect(spy.preparedVolumeIdSets == [Set(["gatevol"])], ".export prepares exactly the referenced volumes")

        // End-to-end: a live DownloadManager sees no enqueue from a .preview resolve.
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("resolver-preview-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let counter = TransferCallCounter()
        let dm = DownloadManager(
            volumesDirectory: dir,
            concurrencyLimit: 1,
            downloadTask: { _ in
                await counter.increment()
                throw URLError(.cancelled)
            },
            onStateChanged: { _ in }
        )
        appState.downloadManager = dm

        let real = CollectionContentResolver(appState: appState, modelContext: context)
        _ = try await real.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .preview)

        let state = await dm.currentState
        #expect(!state.activeVolumeIds.contains("gatevol"))
        #expect(!state.pendingVolumeIds.contains("gatevol"))
        #expect(await counter.count == 0, "a .preview resolve must trigger no transfers")
    }

    // MARK: - ExporterContractTest (Authoring Phase 2b)

    /// Builds the shared exporter-contract fixture: one item of EVERY `CollectionExportItem`
    /// case — a section heading, a rich-text prose block (RTF via `ProseRichText`, exactly as
    /// the native editor stores it), and a resolved document carrying a Zotero item so the
    /// reference exporters have something to emit.
    ///
    /// **Discipline:** every exporter must handle this list without crashing. Whenever a
    /// `CollectionExportItem` case is added (Phases 4–6), extend this fixture and the two
    /// contract tests below in the same commit.
    @MainActor
    private func makeExporterContractFixture() -> (metadata: CollectionExportMetadata,
                                                   items: [CollectionExportItem]) {
        let entry = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 1)
        entry.entryKind = .prose
        entry.text = "Editorial contract prose."
        entry.richText = nil
        let rtf = ProseRichText.exportRTF(from: entry)

        let zotero = ZoteroJSONExporter.Item(
            itemType: "bookSection",
            title: "Contract Memo",
            bookTitle: "Foreign Relations of the United States, Contract Volume",
            date: "1972",
            url: "https://history.state.gov/historicaldocuments/frusvol/d9")
        let doc = CollectionExportDocument(
            documentId: "d9", volumeId: "frusvol", sortOrder: 2,
            title: "Contract Memo",
            bodyText: "Contract body paragraph.",
            citation: "Contract Citation Label",
            historyStateGovURL: "https://history.state.gov/historicaldocuments/frusvol/d9",
            // Phase 5: the related-documents payload rides the document (no new item
            // case) — every rendering format must emit the "See also:" line.
            relatedDocumentCitations: ["Related Contract Citation"],
            zoteroItem: zotero)

        let excerpt = CollectionExportExcerpt(
            text: "Contract excerpt passage.",
            documentId: "d9", volumeId: "frusvol",
            citation: "Contract Excerpt Citation",
            colorTag: "green")

        // Phase 6: a pre-resolved generated apparatus block, exercising every row
        // feature (secondary text, external URL, indent level).
        let generated = CollectionGeneratedBlock(
            type: .archivalSources,
            title: "Contract Apparatus Block",
            rows: [
                CollectionGeneratedRow(text: "Record Group 59"),
                CollectionGeneratedRow(text: "Contract Central Files",
                                       secondaryText: "Documents 1, 2",
                                       url: "https://catalog.archives.gov/id/302021",
                                       indentLevel: 1),
            ])

        let items: [CollectionExportItem] = [
            .heading("Contract Part I", level: 1),
            .prose(CollectionProse.paragraphs(fromRTF: rtf)),
            .document(doc),
            .excerpt(excerpt),                           // Phase 5: frozen quotation
            .heading("Contract Nested Sub", level: 2),   // Phase 4: leveled headings
            .generated(generated),                       // Phase 6: apparatus block
        ]
        return (CollectionExportMetadata(name: "Exporter Contract", note: nil), items)
    }

    @Test("ExporterContract: HTML, DOCX, and PDF render every CollectionExportItem case")
    func exporterContractRenderingFormats() async throws {
        let (metadata, items) = await makeExporterContractFixture()

        // HTML — all three kinds appear, and the document keeps its stable anchor id.
        let htmlURL = try await HTMLCollectionExporter().export(metadata: metadata, items: items)
        let html = try String(contentsOf: htmlURL, encoding: .utf8)
        #expect(html.contains("Contract Part I"))                    // .heading
        #expect(html.contains("class=\"section-heading\""))          // …as a section heading
        #expect(html.contains("<h2 class=\"section-heading\">Contract Part I</h2>"))   // level 1 = pre-Phase-4 h2
        #expect(html.contains("<h3 class=\"section-heading\">Contract Nested Sub</h3>")) // level 2 steps to h3
        #expect(html.contains("Editorial contract prose."))          // .prose
        #expect(html.contains("class=\"prose-block\""))              // …as a prose block
        #expect(html.contains("Contract Citation Label"))            // .document citation heading
        #expect(html.contains("Contract body paragraph."))           // .document body
        #expect(html.contains("id=\"doc-frusvol-d9\""))              // stable document anchor
        #expect(html.contains("Contract excerpt passage."))          // .excerpt passage
        #expect(html.contains("excerpt-block excerpt-green"))        // …styled + colour accent
        #expect(html.contains("class=\"excerpt-source\">Contract Excerpt Citation"))  // source line
        #expect(html.contains("figure.excerpt-block"))               // excerptCSS emitted when used
        #expect(html.contains("class=\"see-also\""))                 // related-documents line
        #expect(html.contains("See also:"))
        #expect(html.contains("Related Contract Citation"))
        #expect(html.contains(".see-also {"))                        // relatedCSS emitted when used
        #expect(html.contains("generated-block generated-archivalSources"))  // .generated section
        #expect(html.contains("class=\"generated-title\">Contract Apparatus Block"))
        #expect(html.contains("Record Group 59"))                    // plain row
        #expect(html.contains("<li class=\"generated-row indent-1\">"))      // indented row
        #expect(html.contains("<a href=\"https://catalog.archives.gov/id/302021\""))  // row link
        #expect(html.contains("class=\"generated-secondary\">Documents 1, 2"))
        #expect(html.contains("section.generated-block"))            // generatedCSS emitted when used
        #expect(html.contains("<li class=\"toc-section\">Contract Apparatus Block</li>"))  // ToC by title

        // DOCX — the stored-mode ZIP keeps document.xml uncompressed, so the emitted XML
        // text appears verbatim in the archive bytes.
        let docxURL = try await DocxCollectionExporter().export(metadata: metadata, items: items)
        let docx = try Data(contentsOf: docxURL)
        func docxContains(_ s: String) -> Bool { docx.range(of: Data(s.utf8)) != nil }
        #expect(docxContains("Contract Part I"))                     // .heading
        #expect(docxContains("Contract Nested Sub"))                 // level-2 heading text
        #expect(docxContains("SectionHeading2"))                     // …styled distinguishably (outlineLvl 1)
        #expect(docxContains("Editorial contract prose."))           // .prose
        #expect(docxContains("Contract Citation Label"))             // .document
        #expect(docxContains("Contract excerpt passage."))           // .excerpt passage
        #expect(docxContains("ExcerptQuote"))                        // …quote-styled paragraphs
        #expect(docxContains("Contract Excerpt Citation"))           // …source line (ExcerptSource)
        #expect(docxContains("ExcerptSource"))
        #expect(docxContains("See also:"))                           // related-documents line
        #expect(docxContains("Related Contract Citation"))
        // .generated block (Phase 6): SectionHeading title (enters Word's ToC field),
        // GeneratedRow rows, a real external hyperlink relationship, and the xmlns:r
        // declaration that appears only when a hyperlink exists.
        #expect(docxContains("Contract Apparatus Block"))
        #expect(docxContains("GeneratedRow"))
        #expect(docxContains("Record Group 59"))
        #expect(docxContains("Documents 1, 2"))
        #expect(docxContains("<w:hyperlink r:id=\"rId3\">"))
        #expect(docxContains("Target=\"https://catalog.archives.gov/id/302021\" TargetMode=\"External\""))
        #expect(docxContains("xmlns:r="))
        #expect(docxContains("<w:ind w:left=\"360\"/>"))             // indent-1 row
        // L34: the contents list is the plan's rows, each linked to a bookmark at its entry, where it was a
        // `TOC` field over the heading styles (whose `\o` range this test held). No field over the styles is
        // left for a TEI heading or a "Summary" label to enter, and no page field (the Word and Pages run).
        #expect(!docxContains("TOC \\o"))
        #expect(docxContains("<w:hyperlink w:anchor=\"frus_row_1\" w:history=\"1\">"))
        #expect(docxContains("<w:bookmarkStart w:id=\"1\" w:name=\"frus_row_1\"/>"))
        #expect(!docxContains("PAGEREF"))
        // An authored level-3 section is a row at its level, at its outline level.
        let deepItems = items + [.heading("Contract Deep Sub", level: 3)]
        let deepDocx = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: metadata, items: deepItems))
        #expect(deepDocx.range(of: Data("<w:ind w:left=\"720\"/></w:pPr>".utf8)) != nil)

        // PDF — content streams aren't byte-searchable, so extract the page text with
        // PDFKit and assert every item kind's content actually made it onto a page
        // (a bare %PDF check cannot catch silently dropped content).
        let pdfURL = try await PDFCollectionExporter().export(metadata: metadata, items: items)
        let pdf = try Data(contentsOf: pdfURL)
        #expect(pdf.prefix(4) == Data([0x25, 0x50, 0x44, 0x46]))     // "%PDF"
        let pdfDocument = try #require(PDFDocument(data: pdf))
        let pdfText = (0..<pdfDocument.pageCount)
            .compactMap { pdfDocument.page(at: $0)?.string }
            .joined(separator: "\n")
        #expect(pdfText.contains("Contract Part I"))                 // .heading
        #expect(pdfText.contains("Contract Nested Sub"))             // level-2 heading (indent/size stepped)
        #expect(pdfText.contains("Editorial contract prose."))      // .prose
        #expect(pdfText.contains("Contract body paragraph."))       // .document body
        #expect(pdfText.contains("Contract excerpt passage."))      // .excerpt passage
        #expect(pdfText.contains("Contract Excerpt Citation"))      // …source line
        #expect(pdfText.contains("See also:"))                      // related-documents line
        #expect(pdfText.contains("Related Contract Citation"))
        #expect(pdfText.contains("Contract Apparatus Block"))       // .generated title (body + cover ToC)
        #expect(pdfText.contains("Record Group 59"))                // …row
        #expect(pdfText.contains("Documents 1, 2"))                 // …secondary text
        #expect(pdfText.contains("catalog.archives.gov/id/302021")) // …URL as visible text (v1.14 tradeoff)
    }

    @Test("ExporterContract: Zotero RIS and BibTeX export the document and skip structural items")
    func exporterContractReferenceFormats() async throws {
        let (metadata, items) = await makeExporterContractFixture()

        // Zotero RIS — a flat reference list: exactly one record (the document);
        // headings and prose have no Zotero representation and are legitimately dropped.
        let risURL = try await ZoteroCollectionExporter().export(metadata: metadata, items: items)
        let ris = try String(contentsOf: risURL, encoding: .utf8)
        #expect(ris.components(separatedBy: "TY  - ").count - 1 == 1)
        #expect(ris.contains("Contract Memo"))
        #expect(!ris.contains("Contract Part I"))
        #expect(!ris.contains("Editorial contract prose."))
        #expect(!ris.contains("Contract excerpt passage."))   // excerpts skipped by design
        #expect(!ris.contains("Related Contract Citation"))   // related docs skipped too
        #expect(!ris.contains("Contract Apparatus Block"))    // generated blocks skipped too
        #expect(!ris.contains("Record Group 59"))

        // BibTeX — same discipline; records are keyed volumeId_documentId.
        let bibURL = try await BibTeXCollectionExporter().export(metadata: metadata, items: items)
        let bib = try String(contentsOf: bibURL, encoding: .utf8)
        #expect(bib.contains("@incollection{frusvol_d9,"))
        #expect(bib.contains("Contract Memo"))
        #expect(!bib.contains("Contract Part I"))
        #expect(!bib.contains("Editorial contract prose."))
        #expect(!bib.contains("Contract excerpt passage."))   // excerpts skipped by design
        #expect(!bib.contains("Related Contract Citation"))   // related docs skipped too
        #expect(!bib.contains("Contract Apparatus Block"))    // generated blocks skipped too
        #expect(!bib.contains("Record Group 59"))
    }

    @Test("SharedRenderer: the HTML export file is byte-identical to CollectionItemHTMLRenderer.pageHTML")
    func htmlExportMatchesSharedRenderer() async throws {
        // The no-drift guarantee of Authoring Phase 2b: the exporter writes exactly what the
        // shared renderer assembles, so the live preview (same pageHTML call) cannot diverge
        // from the exported file.
        let (metadata, items) = await makeExporterContractFixture()
        let options = CollectionExportOptions()

        let url = try await HTMLCollectionExporter().export(
            metadata: metadata, items: items, options: options)
        let exported = try String(contentsOf: url, encoding: .utf8)
        let assembled = CollectionItemHTMLRenderer(options: options)
            .pageHTML(metadata: metadata, items: items)
        #expect(exported == assembled)
    }

    // MARK: - Phase 4 publication frame

    @Test("Phase4 frame: a collection using no new feature emits the exact pre-Phase-4 HTML")
    func htmlFrameDormantByteCompat() {
        // Frozen pre-Phase-4 fragments: these literals are the byte-identity contract for
        // old collections — a change here means already-exported files would re-export
        // differently, which the migration section of the authoring scope forbids.
        let doc = CollectionExportDocument(
            documentId: "d1", volumeId: "v1", sortOrder: 1,
            title: "Memo", bodyText: "Body.",
            citation: "Plain Citation",
            historyStateGovURL: "")
        let items: [CollectionExportItem] = [.heading("Part I", level: 1), .document(doc)]
        let metadata = CollectionExportMetadata(name: "Plain", note: "A note.")
        let renderer = CollectionItemHTMLRenderer()

        // Header block: no subtitle/author lines when unset.
        #expect(renderer.headerHTML(metadata: metadata) ==
                "<header>\n  <h1>Plain</h1>\n  <p class=\"collection-note\">A note.</p>\n</header>\n\n")

        // Level-1 heading fragment: the exact pre-Phase-4 <h2>.
        #expect(renderer.itemHTML(.heading("Part I", level: 1)) ==
                "<h2 class=\"section-heading\">Part I</h2>\n\n")

        // All-level-1 ToC: a flat list — no nested markup. Since L34 (#1993) the list writes its own
        // numbers, the documents' alone, and keeps its list role without the browser's markers.
        #expect(renderer.tableOfContentsHTML(for: items) ==
                "<nav>\n  <h2>Contents</h2>\n  <ol role=\"list\">\n"
                + "    <li class=\"toc-section\">Part I</li>\n"
                + "    <li class=\"toc-document\"><a href=\"#doc-v1-d1\"><span class=\"toc-number\">1.</span> Plain Citation</a></li>\n"
                + "  </ol>\n</nav>\n\n")

        // Full page: no frame markup and no frame/preview stylesheet layers — the shared
        // CSS runs straight into the closing </style> exactly as before Phase 4.
        let page = renderer.pageHTML(metadata: metadata, items: items)
        #expect(!page.contains("toc-sub"))
        #expect(!page.contains("collection-subtitle"))
        #expect(!page.contains("collection-author"))
        #expect(!page.contains("collection-project"))   // #377 Phase 4 provenance layer stays dormant
        #expect(!page.contains("colophon"))
        #expect(!page.contains("headnote"))   // Phase 5 layer stays dormant too
        #expect(!page.contains("excerpt"))    // Phase 5 excerpt layer stays dormant too
        #expect(!page.contains("see-also"))   // Phase 5 related-documents layer too
        #expect(!page.contains("See also"))
        #expect(!page.contains("generated-block"))   // Phase 6 apparatus layer stays dormant too
        #expect(!page.contains("ai-attribution"))    // AI-attribution layer stays dormant too
        #expect(page.contains(CollectionItemHTMLRenderer.embeddedCSS + "\n  </style>"))
    }

    @Test("Phase4 provenance: projectProvenance gates on the toggle + a non-empty active project name")
    func projectProvenanceGating() {
        // Enabled + active project → name + question.
        let on = CollectionExportMetadata.projectProvenance(
            enabled: true, projectName: "Cuban Missile Crisis", researchQuestion: "How was ExComm briefed?")
        #expect(on.name == "Cuban Missile Crisis")
        #expect(on.question == "How was ExComm briefed?")
        // Disabled → nothing, even with an active project.
        let off = CollectionExportMetadata.projectProvenance(
            enabled: false, projectName: "X", researchQuestion: "Q")
        #expect(off.name == nil && off.question == nil)
        // Enabled but no active project → nothing.
        #expect(CollectionExportMetadata.projectProvenance(
            enabled: true, projectName: nil, researchQuestion: nil).name == nil)
        // Blank name → nothing (the name is the anchor).
        #expect(CollectionExportMetadata.projectProvenance(
            enabled: true, projectName: "   ", researchQuestion: "Q").name == nil)
        // Blank question → dropped, but the name is kept.
        let noQ = CollectionExportMetadata.projectProvenance(
            enabled: true, projectName: "P", researchQuestion: "  ")
        #expect(noQ.name == "P" && noQ.question == nil)
    }

    @Test("Phase4 provenance: headerHTML places the project line after the author, before the note")
    func htmlProjectProvenancePlacement() {
        let metadata = CollectionExportMetadata(
            name: "Berlin", note: "A note.", authorLine: "The Researcher",
            projectName: "Berlin Crisis", projectResearchQuestion: "Who decided?")
        let html = CollectionItemHTMLRenderer().headerHTML(metadata: metadata)
        #expect(html.contains("<p class=\"collection-project\">Project: Berlin Crisis</p>"))
        #expect(html.contains("<p class=\"collection-project-question\">Who decided?</p>"))
        // Order: author < project < question < note.
        let iAuthor = html.range(of: "collection-author")!.lowerBound
        let iProject = html.range(of: "collection-project\"")!.lowerBound
        let iQuestion = html.range(of: "collection-project-question")!.lowerBound
        let iNote = html.range(of: "collection-note")!.lowerBound
        #expect(iAuthor < iProject && iProject < iQuestion && iQuestion < iNote)
        // No project markup when the name is absent (matches the dormant byte-compat contract).
        let bare = CollectionExportMetadata(name: "Berlin", note: "A note.")
        #expect(!CollectionItemHTMLRenderer().headerHTML(metadata: bare).contains("collection-project"))
    }

    @Test("Phase4 frame: nested headings produce nested ToC lists and stepped heading tags")
    func htmlNestedToCStructure() {
        let d1 = CollectionExportDocument(documentId: "d1", volumeId: "v1", sortOrder: 1,
                                          title: "t1", bodyText: "", citation: "Doc One")
        let d2 = CollectionExportDocument(documentId: "d2", volumeId: "v1", sortOrder: 3,
                                          title: "t2", bodyText: "", citation: "Doc Two")
        let items: [CollectionExportItem] = [
            .heading("Part I", level: 1), .document(d1),
            .heading("Section A", level: 2), .document(d2),
            .heading("Detail 1", level: 3),
            .heading("Part II", level: 1),
        ]
        let renderer = CollectionItemHTMLRenderer()
        let toc = renderer.tableOfContentsHTML(for: items)

        // Two nested lists open (level 2 and level 3) and both close again.
        #expect(toc.components(separatedBy: "<li class=\"toc-sub\"><ol role=\"list\">").count - 1 == 2)
        #expect(toc.components(separatedBy: "</ol></li>").count - 1 == 2)
        // The document after the level-2 heading nests inside the sub-list (deeper indent), its number
        // the second document's (#1993).
        #expect(toc.contains("      <li class=\"toc-document\"><a href=\"#doc-v1-d2\"><span class=\"toc-number\">2.</span> Doc Two</a></li>"))
        // Part II returns to base level after both closes.
        if let lastClose = toc.range(of: "</ol></li>", options: .backwards),
           let partII = toc.range(of: "    <li class=\"toc-section\">Part II</li>") {
            #expect(lastClose.upperBound <= partII.lowerBound)
        } else {
            Issue.record("expected nested closes and a base-level Part II row in the ToC")
        }

        // Heading fragments step h2 → h3 → h4; absurd synced levels clamp to the deepest tag.
        #expect(renderer.itemHTML(.heading("Section A", level: 2)).hasPrefix("<h3 class=\"section-heading\">"))
        #expect(renderer.itemHTML(.heading("Detail 1", level: 3)).hasPrefix("<h4 class=\"section-heading\">"))
        #expect(renderer.itemHTML(.heading("X", level: 42)).hasPrefix("<h4 class=\"section-heading\">"))
        #expect(renderer.itemHTML(.heading("Y", level: -7)).hasPrefix("<h2 class=\"section-heading\">"))
    }

    @Test("Phase4 frame: title page, introduction, and colophon appear in all three formats only when set")
    func frontMatterAcrossFormats() async throws {
        let doc = CollectionExportDocument(
            documentId: "d1", volumeId: "frusframe", sortOrder: 1,
            title: "Framed Memo", bodyText: "Framed body paragraph.",
            citation: "Framed Citation")
        let introRTF = try #require(ProseRichText.exportRTF(
            richText: nil, plainText: "An introduction to the record."))
        // The resolver emits the introduction as the leading .prose item (metadata carries
        // the title page + colophon opt-in) — mirror that shape here.
        let framedItems: [CollectionExportItem] = [
            .prose(CollectionProse.paragraphs(fromRTF: introRTF)), .heading("Part I", level: 1), .document(doc)]
        let plainItems: [CollectionExportItem] = [
            .heading("Part I", level: 1), .document(doc)]
        let framed = CollectionExportMetadata(
            name: "Framed", note: nil, subtitle: "A Documentary Record",
            authorLine: "Assembled by the Researcher", includeColophon: true)
        let plain = CollectionExportMetadata(name: "Framed", note: nil)

        // HTML — present when set…
        let htmlOnURL = try await HTMLCollectionExporter().export(metadata: framed, items: framedItems)
        let htmlOn = try String(contentsOf: htmlOnURL, encoding: .utf8)
        #expect(htmlOn.contains("class=\"collection-subtitle\">A Documentary Record"))
        #expect(htmlOn.contains("class=\"collection-author\">Assembled by the Researcher"))
        #expect(htmlOn.contains("An introduction to the record."))
        #expect(htmlOn.contains("<footer class=\"colophon\">"))
        #expect(htmlOn.contains("Compiled with FRUS Explorer"))
        #expect(htmlOn.contains("1 document"))
        // …and absent when not.
        let htmlOffURL = try await HTMLCollectionExporter().export(metadata: plain, items: plainItems)
        let htmlOff = try String(contentsOf: htmlOffURL, encoding: .utf8)
        #expect(!htmlOff.contains("collection-subtitle"))
        #expect(!htmlOff.contains("collection-author"))
        #expect(!htmlOff.contains("colophon"))
        #expect(!htmlOff.contains("Compiled with FRUS Explorer"))

        // DOCX — the stored-mode ZIP keeps document.xml uncompressed.
        let docxOn = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: framed, items: framedItems))
        func onContains(_ s: String) -> Bool { docxOn.range(of: Data(s.utf8)) != nil }
        #expect(onContains("A Documentary Record"))
        #expect(onContains("CollectionSubtitle"))       // subtitle style referenced
        #expect(onContains("Assembled by the Researcher"))
        #expect(onContains("An introduction to the record."))
        #expect(onContains("Compiled with FRUS Explorer"))
        let docxOff = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: plain, items: plainItems))
        func offContains(_ s: String) -> Bool { docxOff.range(of: Data(s.utf8)) != nil }
        #expect(!offContains("A Documentary Record"))
        #expect(!offContains("Assembled by the Researcher"))
        #expect(!offContains("Compiled with FRUS Explorer"))

        // PDF — extract page text with PDFKit.
        let pdfOn = try Data(contentsOf: try await PDFCollectionExporter().export(
            metadata: framed, items: framedItems))
        let pdfOnDoc = try #require(PDFDocument(data: pdfOn))
        let pdfOnText = (0..<pdfOnDoc.pageCount)
            .compactMap { pdfOnDoc.page(at: $0)?.string }.joined(separator: "\n")
        #expect(pdfOnText.contains("A Documentary Record"))
        #expect(pdfOnText.contains("Assembled by the Researcher"))
        #expect(pdfOnText.contains("An introduction to the record."))
        #expect(pdfOnText.contains("Compiled with FRUS Explorer"))
        let pdfOff = try Data(contentsOf: try await PDFCollectionExporter().export(
            metadata: plain, items: plainItems))
        let pdfOffDoc = try #require(PDFDocument(data: pdfOff))
        let pdfOffText = (0..<pdfOffDoc.pageCount)
            .compactMap { pdfOffDoc.page(at: $0)?.string }.joined(separator: "\n")
        #expect(!pdfOffText.contains("A Documentary Record"))
        #expect(!pdfOffText.contains("Compiled with FRUS Explorer"))
    }

    @Test("Phase4 frame: the resolver prepends a set introduction as the leading prose item")
    @MainActor
    func resolverIntroductionItem() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let coll = Collection(name: "Framed")
        context.insert(coll)
        let heading = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        heading.entryKind = .heading
        heading.text = "Part I"
        context.insert(heading)
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)

        // No introduction → the pre-Phase-4 item list, exactly.
        let bare = try await resolver.resolve(
            collection: coll, entries: [heading], allNotes: [], purpose: .preview)
        #expect(bare.map(kindLabel) == ["heading"])

        // Plain-text introduction → a leading .prose item carrying it, decoded from its RTF.
        coll.introductionText = "Why these documents matter."
        let framed = try await resolver.resolve(
            collection: coll, entries: [heading], allNotes: [], purpose: .preview)
        #expect(framed.map(kindLabel) == ["prose", "heading"])
        if case .prose(let paragraphs) = framed[0] {
            #expect(paragraphs.map { $0.map(\.text).joined() } == ["Why these documents matter."])
        } else {
            Issue.record("framed[0] should be the introduction prose item")
        }
        if case .heading(_, let level) = framed[1] { #expect(level == 1) }

        // Rich introduction wins over the plain projection.
        let richNS = NSAttributedString(string: "Rich introduction.")
        // Bind through an explicit `Data` so #require actually unwraps: assigning straight
        // into the `Data?` property let T infer as `Data?`, so the macro asserted nothing.
        let richRTF: Data = try #require(ProseRichText.rtfData(from: richNS))
        coll.introductionRichText = richRTF
        let rich = try await resolver.resolve(
            collection: coll, entries: [heading], allNotes: [], purpose: .preview)
        if case .prose(let paragraphs) = rich[0] {
            #expect(paragraphs.map { $0.map(\.text).joined() } == ["Rich introduction."])
        } else {
            Issue.record("rich[0] should be the introduction prose item")
        }
    }

    // MARK: - Phase 3: Citation line pipeline (Add Documents sheet)

    /// A document-level citation match with the given strategy.
    private static func makeMatch(
        documentId: String, volumeId: String = "frus1969-76v01",
        rank: Int = 1, strategy: MatchStrategy = .exactDocumentNumber,
        note: String? = nil
    ) -> CitationMatch {
        CitationMatch(documentId: documentId, volumeId: volumeId, rank: rank,
                      matchStrategy: strategy, confidenceLabel: "label-\(rank)",
                      correctionNote: note)
    }

    @Test("AddDocuments citations: line splitting drops empty lines and trims whitespace")
    func citationLineSplitting() {
        let text = "  FRUS, 1969–76, I, doc. 15  \n\n\nline two\n   \nline three\n"
        let lines = CollectionCitationLineResolver.lines(from: text)
        #expect(lines == ["FRUS, 1969–76, I, doc. 15", "line two", "line three"])
    }

    /// A manifest row for the Add Documents link tests.
    private static func manifestVolume(_ volumeId: String, _ subseries: String,
                                       _ title: String) -> VolumeManifestEntry {
        VolumeManifestEntry(volumeId: volumeId, filename: "\(volumeId).xml", subseries: subseries,
                            title: title, dateRange: DateRange(earliest: nil, latest: nil),
                            publicationDate: "1942", status: .published, editors: [],
                            generalEditor: nil, sizeBytes: 0, tags: [])
    }

    @Test("AddDocuments citations: a history.state.gov link resolves to the volume as the manifest spells it, never to a volume the manifest lacks (#1502)")
    func citationURLRecognition() async {
        // The real parser and the real matcher over a manifest, none of it downloaded: a link's
        // volume is found in the manifest, and its document taken on the link's word, since the
        // volume cannot be searched yet.
        let entries = [
            Self.manifestVolume("frus1919Parisv01", "1919",
                                "Papers Relating to the Foreign Relations of the United States, The Paris Peace Conference, 1919, Volume I"),
            Self.manifestVolume("frus1969-76v01", "1969-76",
                                "Foreign Relations of the United States, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972"),
            Self.manifestVolume("frus1861", "1861",
                                "Message of the President of the United States to the Two Houses of Congress"),
        ]
        let manifest = await MainActor.run { ManifestStore(bundledEntries: entries) }
        let engine = CitationMatchingEngine(manifestStore: manifest, searchService: nil,
                                            pageRangeStore: nil, downloadedVolumeIds: [])
        let parser = CitationParser()
        let resolver = CollectionCitationLineResolver(
            parse: { parser.parse($0) },
            match: { try await engine.match(input: $0) })
        func resolve(_ line: String) async -> CollectionCitationLineResolver.Outcome {
            await resolver.resolve(line: line)
        }

        // #1502: 51 of the 553 volume ids are mixed-case. The link was lower-cased into
        // `frus1919parisv01`, an id no volume has, and added as resolved; on a case-insensitive
        // file system (the Simulator's, a default Mac volume) its XML still opened, which is why
        // this pins the id and not the body. Pasted as the site spells it, and retyped — all in
        // capitals too, whose `D12` is `d12`: no document id in the corpus begins with a capital
        // `D`, and kept as written it named no document once the volume came down (review round 1).
        for link in ["https://history.state.gov/historicaldocuments/frus1919Parisv01/d12",
                     "https://history.state.gov/historicaldocuments/frus1919parisv01/d12",
                     "HTTPS://HISTORY.STATE.GOV/HISTORICALDOCUMENTS/FRUS1919PARISV01/D12"] {
            #expect(await resolve(link) == .resolved(volumeId: "frus1919Parisv01", documentId: "d12", note: nil),
                    "\(link)")
        }
        // Embedded in a line, and a lower-case volume, as before.
        #expect(await resolve("see https://history.state.gov/historicaldocuments/frus1969-76v01/d42 for details")
                == .resolved(volumeId: "frus1969-76v01", documentId: "d42", note: nil))
        #expect(await resolve("https://history.state.gov/historicaldocuments/frus1861/d7")
                == .resolved(volumeId: "frus1861", documentId: "d7", note: nil))
        // A letter-suffixed document is a numbered one: the old matcher's `d\d+\b` refused it.
        #expect(await resolve("https://history.state.gov/historicaldocuments/frus1969-76v01/d373a")
                == .resolved(volumeId: "frus1969-76v01", documentId: "d373a", note: nil))

        // A volume the manifest does not have is never added: the old matcher resolved it anyway.
        // Nor is a path that is no FRUS volume.
        for line in ["https://history.state.gov/historicaldocuments/frus1999v99/d1",
                     "https://history.state.gov/historicaldocuments/about-frus/d1"] {
            let outcome = await resolve(line)
            if case .unresolved = outcome {} else { Issue.record("\(line) must stay unresolved: \(outcome)") }
        }
        // A link naming no document, or a segment only the volume's index could tell from a
        // chapter, stays unresolved with the matcher's "download" explanation.
        for line in ["https://history.state.gov/historicaldocuments/frus1969-76v01",
                     "https://history.state.gov/historicaldocuments/frus1969-76v01/ch3"] {
            #expect(await resolve(line) == .unresolved(reason: ConfidenceLabels.manifestOnly), "\(line)")
        }
    }

    @Test("AddDocuments citations: a link resolves on its own word only for its own volume, offered for download or not yet indexed, and a numbered document (#1502, #1522)")
    func unsearchableLinkDocumentConjuncts() {
        let reference = CitationExactReference(volumeId: "frus1919parisv01", documentId: "d12")
        let volumeOnly = CitationMatch(documentId: "", volumeId: "frus1919Parisv01", rank: 1,
                                       matchStrategy: .manifestOnly,
                                       confidenceLabel: ConfidenceLabels.manifestOnly,
                                       requiresDownload: true)
        // Every conjunct met: the manifest's volume id, the link's document id as written.
        let linked = CollectionCitationLineResolver.unsearchableLinkDocument(reference, volumeOnly: volumeOnly)
        #expect(linked?.volumeId == "frus1919Parisv01" && linked?.documentId == "d12")
        // The other row a volume that cannot be searched yet gives: downloaded, not yet indexed
        // (#1522). Its document is taken on the link's word too.
        let notYetIndexed = CitationMatch(documentId: "", volumeId: "frus1919Parisv01", rank: 1,
                                          matchStrategy: .manifestOnly,
                                          confidenceLabel: ConfidenceLabels.notYetIndexed, awaitingIndex: true)
        let waiting = CollectionCitationLineResolver.unsearchableLinkDocument(reference, volumeOnly: notYetIndexed)
        #expect(waiting?.volumeId == "frus1919Parisv01" && waiting?.documentId == "d12",
                "\(String(describing: waiting))")
        // Its `d` in lower case and its suffix as written (review round 1): no document id begins
        // with a capital `D`, and `d550A` is a real one (frus1955-57v03mSupp's).
        for (segment, documentId) in [("D12", "d12"), ("D550A", "d550A"), ("d373a", "d373a")] {
            let folded = CollectionCitationLineResolver.unsearchableLinkDocument(
                CitationExactReference(volumeId: "frus1919parisv01", documentId: segment), volumeOnly: volumeOnly)
            #expect(folded?.documentId == documentId, "\(segment) → \(String(describing: folded))")
        }
        // One conjunct failed per row.
        let refusals: [(String, CitationExactReference?, CitationMatch?)] = [
            ("no link", nil, volumeOnly),
            ("a link naming no document", CitationExactReference(volumeId: "frus1919parisv01", documentId: nil), volumeOnly),
            ("no row from the matcher", reference, nil),
            ("a downloaded volume whose index holds nothing the link names", reference,
             CitationMatch(documentId: "", volumeId: "frus1919Parisv01", rank: 1, matchStrategy: .manifestOnly,
                           confidenceLabel: ConfidenceLabels.linkVolumeOnly, requiresDownload: false)),
            ("a document row in a volume not yet indexed", reference,
             CitationMatch(documentId: "d12", volumeId: "frus1919Parisv01", rank: 1, matchStrategy: .manifestOnly,
                           confidenceLabel: ConfidenceLabels.notYetIndexed, awaitingIndex: true)),
            ("another volume not yet indexed", reference,
             CitationMatch(documentId: "", volumeId: "frus1919Parisv02", rank: 1, matchStrategy: .manifestOnly,
                           confidenceLabel: ConfidenceLabels.notYetIndexed, awaitingIndex: true)),
            ("a chapter of a volume not yet indexed", CitationExactReference(volumeId: "frus1919parisv01", documentId: "ch3"),
             notYetIndexed),
            ("a document row", reference,
             CitationMatch(documentId: "d12", volumeId: "frus1919Parisv01", rank: 1, matchStrategy: .manifestOnly,
                           confidenceLabel: ConfidenceLabels.manifestOnly, requiresDownload: true)),
            ("another volume's row", reference,
             CitationMatch(documentId: "", volumeId: "frus1919Parisv02", rank: 1, matchStrategy: .manifestOnly,
                           confidenceLabel: ConfidenceLabels.manifestOnly, requiresDownload: true)),
            ("a chapter", CitationExactReference(volumeId: "frus1919parisv01", documentId: "ch3"), volumeOnly),
        ]
        for (name, reference, row) in refusals {
            #expect(CollectionCitationLineResolver.unsearchableLinkDocument(reference, volumeOnly: row) == nil, "\(name)")
        }
    }

    @Test("AddDocuments citations: resolved / ambiguous / unresolved bucketing from injected results")
    func citationLineBucketing() async {
        // Injected matcher: behavior keyed off the parsed document number — the engine
        // is never constructed (the per-line pipeline takes parse/match closures).
        let resolver = CollectionCitationLineResolver(
            parse: { CitationParser().parse($0) },
            match: { input in
                switch input.documentNumber {
                case "1": // lone exact match → resolved
                    return [Self.makeMatch(documentId: "d1")]
                case "2": // best-guess strategy → ambiguous, top match surfaced
                    return [Self.makeMatch(documentId: "d90", rank: 1,
                                           strategy: .bestGuess(explanation: "this volume does not match the cited part 2"))]
                case "3": // several document-level candidates, none exact → ambiguous
                    return [Self.makeMatch(documentId: "d3", volumeId: "frusA", rank: 1,
                                           strategy: .pageRange),
                            Self.makeMatch(documentId: "d3", volumeId: "frusB", rank: 2,
                                           strategy: .pageRange)]
                case "4": // volume-only result (un-downloaded volume) → unresolved w/ reason
                    return [CitationMatch(documentId: "", volumeId: "frusC", rank: 1,
                                          matchStrategy: .manifestOnly,
                                          confidenceLabel: "Volume identified",
                                          requiresDownload: true)]
                default:  // nothing at all
                    return []
                }
            })

        let text = """
        FRUS, 1969-76, vol. I, doc. 1
        FRUS, 1969-76, vol. I, doc. 2
        FRUS, 1969-76, vol. I, doc. 3
        FRUS, 1969-76, vol. I, doc. 4
        FRUS, 1969-76, vol. I, doc. 5
        not a citation at all
        """
        let results = await resolver.resolve(text: text)
        #expect(results.count == 6)

        // Line 1: lone exact → resolved.
        #expect(results[0].outcome == .resolved(volumeId: "frus1969-76v01",
                                                documentId: "d1", note: nil))
        // Line 2: best-guess strategy → ambiguous with the engine's rank note.
        guard case .ambiguous(let vol2, let doc2, _) = results[1].outcome else {
            Issue.record("expected ambiguous, got \(results[1].outcome)"); return
        }
        #expect(vol2 == "frus1969-76v01" && doc2 == "d90")
        // Line 3: competing candidates → ambiguous, top match surfaced with count.
        guard case .ambiguous(let vol3, let doc3, let note3) = results[2].outcome else {
            Issue.record("expected ambiguous, got \(results[2].outcome)"); return
        }
        #expect(vol3 == "frusA" && doc3 == "d3")
        #expect(note3.contains("2"))
        // Line 4: volume-only → unresolved carrying the engine's explanation.
        #expect(results[3].outcome == .unresolved(reason: "Volume identified"))
        // Line 5: empty result set → unresolved.
        guard case .unresolved = results[4].outcome else {
            Issue.record("expected unresolved, got \(results[4].outcome)"); return
        }
        // Line 6: unparseable → unresolved, never silently dropped.
        guard case .unresolved = results[5].outcome else {
            Issue.record("expected unresolved, got \(results[5].outcome)"); return
        }
    }

    @Test("AddDocuments citations: a matcher error buckets the line as unresolved")
    func citationLineMatchError() async {
        struct StubError: LocalizedError {
            var errorDescription: String? { "index unavailable" }
        }
        let resolver = CollectionCitationLineResolver(
            parse: { CitationParser().parse($0) },
            match: { _ in throw StubError() })
        let outcome = await resolver.resolve(line: "FRUS, 1969-76, vol. I, doc. 12")
        #expect(outcome == .unresolved(reason: "index unavailable"))
    }

    @Test("AddDocuments citations: a volume-only candidate outranking the document hit downgrades to ambiguous")
    func citationOutrankedByVolumeOnlyCandidate() async {
        // Engine shape when the rank-1 volume isn't downloaded: manifestOnly(volA, rank 1)
        // then exactDocumentNumber(volB, rank 2). The old bucketer filtered volume-only
        // matches away and confidently resolved to volB, discarding the engine's own
        // top-ranked candidate.
        let resolver = CollectionCitationLineResolver(
            parse: { CitationParser().parse($0) },
            match: { _ in
                [CitationMatch(documentId: "", volumeId: "frus1969-76v01", rank: 1,
                               matchStrategy: .manifestOnly,
                               confidenceLabel: "Volume identified — download to find the specific document",
                               requiresDownload: true),
                 Self.makeMatch(documentId: "d4", volumeId: "frus1969-76v02", rank: 2)]
            })
        let outcome = await resolver.resolve(line: "FRUS, 1969-76, vol. I, doc. 4")
        guard case .ambiguous(let vol, let doc, let note) = outcome else {
            Issue.record("expected ambiguous, got \(outcome)"); return
        }
        #expect(vol == "frus1969-76v02" && doc == "d4")
        // The note surfaces the discarded higher-ranked competitor.
        #expect(note.contains("frus1969-76v01"))
    }

    @Test("AddDocuments citations: a parse with no volume identity never resolves confidently")
    func citationNoVolumeIdentityIsAtMostAmbiguous() async {
        // A bare "Document 129" parses with neither subseries nor volume number, so
        // the engine matched against an arbitrary manifest prefix — even a lone
        // exact-strategy hit is a guess, not a resolution.
        let resolver = CollectionCitationLineResolver(
            parse: { line in CitationInput(rawText: line, documentNumber: "129") },
            match: { _ in
                [Self.makeMatch(documentId: "d129", volumeId: "frus1861",
                                strategy: .superimposedDocumentNumber)]
            })
        let outcome = await resolver.resolve(line: "Document 129")
        guard case .ambiguous(let vol, let doc, _) = outcome else {
            Issue.record("expected ambiguous, got \(outcome)"); return
        }
        #expect(vol == "frus1861" && doc == "d129")
    }

    // MARK: - Phase 3: Tag-union gathering

    @Test("AddDocuments tags: note tags ∪ DocumentTagAssignment, deduplicated, notes first")
    @MainActor
    func tagUnionGathering() throws {
        let tagId = UUID()
        let otherTag = UUID()

        let note1 = ResearchNote(documentId: "d1", volumeId: "v1", bodyText: "a")
        note1.userTagIds = [tagId]
        let note2 = ResearchNote(documentId: "d2", volumeId: "v1", bodyText: "b")
        note2.userTagIds = [tagId, otherTag]
        let noteOther = ResearchNote(documentId: "d9", volumeId: "v1", bodyText: "c")
        noteOther.userTagIds = [otherTag]

        let assignments = [
            DocumentTagAssignment(volumeId: "v1", documentId: "d2", tagId: tagId), // dup of note2
            DocumentTagAssignment(volumeId: "v2", documentId: "d3", tagId: tagId), // unique
            DocumentTagAssignment(volumeId: "v2", documentId: "d4", tagId: otherTag), // wrong tag
        ]

        let refs = CollectionDocumentDiscovery.tagDocumentRefs(
            tagId: tagId, notes: [note1, note2, noteOther], assignments: assignments)

        #expect(refs.map { "\($0.volumeId)/\($0.documentId)" } == ["v1/d1", "v1/d2", "v2/d3"])
    }

    // MARK: - Phase 3: Duplicate detection (A4)

    @Test("A4 duplicates: duplicateDocumentKeys flags only repeated document entries")
    @MainActor
    func duplicateKeyDetection() throws {
        let collectionId = UUID()
        func entry(_ doc: String, _ vol: String, kind: CollectionEntryKind = .document,
                   order: Int) -> CollectionEntry {
            let e = CollectionEntry(collectionId: collectionId, documentId: doc,
                                    volumeId: vol, sortOrder: order)
            e.entryKind = kind
            return e
        }
        let entries = [
            entry("d1", "v1", order: 0),
            entry("d2", "v1", order: 1),
            entry("d1", "v1", order: 2),               // duplicate of d1
            entry("d1", "v2", order: 3),               // same doc id, different volume — not a dup
            entry("", "", kind: .heading, order: 4),   // structural entries never count
            entry("", "", kind: .heading, order: 5),
        ]
        let dups = CollectionDocumentDiscovery.duplicateDocumentKeys(in: entries)
        #expect(dups == ["v1/d1"])
    }

    @Test("A4 duplicates: appendEntries no longer skips documents already in the collection")
    @MainActor
    func appendEntriesAllowsDuplicates() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)

        let collection = Collection(name: "Dup Test")
        context.insert(collection)
        var entries: [CollectionEntry] = []

        CollectionDocumentDiscovery.appendEntries(
            [(documentId: "d1", volumeId: "v1"), (documentId: "d2", volumeId: "v1")],
            collection: collection, sortedEntries: &entries, modelContext: context)
        // Re-adding d1 (plus a new d3) appends BOTH — duplicates allowed (A4).
        CollectionDocumentDiscovery.appendEntries(
            [(documentId: "d1", volumeId: "v1"), (documentId: "d3", volumeId: "v2")],
            collection: collection, sortedEntries: &entries, modelContext: context)

        #expect(entries.map(\.documentId) == ["d1", "d2", "d1", "d3"])
        #expect(entries.map(\.sortOrder) == [0, 1, 2, 3])
        #expect(entries.allSatisfy { $0.collection === collection })
        // The repeated document is exactly what the badge set reports.
        #expect(CollectionDocumentDiscovery.duplicateDocumentKeys(in: entries) == ["v1/d1"])
    }

    // MARK: - CollectionOutlineTests (Authoring Phase 4)

    /// Builds one detached entry for outline tests (no persistence needed — the outline
    /// is a pure derivation).
    private func outlineEntry(kind: CollectionEntryKind, level: Int = 1, order: Int,
                              depthOverride: String? = nil,
                              text: String? = nil) -> CollectionEntry {
        let e = CollectionEntry(collectionId: UUID(), documentId: kind == .document ? "d\(order)" : "",
                                volumeId: kind == .document ? "vol" : "", sortOrder: order)
        e.entryKind = kind
        e.level = level
        e.bodyDepthOverride = depthOverride
        e.text = text
        return e
    }

    @Test("Outline: linearize sorts by sortOrder, nests by level, clamps to 1...3, and corrects orphan jumps")
    func outlineLinearization() {
        let h1 = outlineEntry(kind: .heading, level: 1, order: 0)
        let d1 = outlineEntry(kind: .document, order: 1)
        let h2 = outlineEntry(kind: .heading, level: 2, order: 2)
        let d2 = outlineEntry(kind: .document, order: 3)
        let h3 = outlineEntry(kind: .heading, level: 99, order: 4)   // clamps to 3
        let h4 = outlineEntry(kind: .heading, level: -5, order: 5)   // clamps to 1
        let orphan = outlineEntry(kind: .heading, level: 3, order: 6) // jump 1→3: clamps to 2
        let preHeadingDoc = outlineEntry(kind: .document, order: -1)  // before any heading

        // Passed shuffled to prove sortOrder wins.
        let items = CollectionOutline.linearize([h3, d1, orphan, h1, h4, d2, h2, preHeadingDoc])
        #expect(items.map(\.entry.sortOrder) == [-1, 0, 1, 2, 3, 4, 5, 6])
        // Depths: doc before headings = 0; docs take the owning heading's level;
        // 99 clamps to 3 (2+1 also allows 3); -5 clamps to 1; the 1→3 jump clamps to 2.
        #expect(items.map(\.depth) == [0, 1, 1, 2, 2, 3, 1, 2])
        // Linearize never mutates the model.
        #expect(h3.level == 99)
        #expect(orphan.level == 3)

        // A first heading deeper than 1 resolves to 1 (no parent exists).
        let deepFirst = CollectionOutline.linearize([outlineEntry(kind: .heading, level: 3, order: 0)])
        #expect(deepFirst.map(\.depth) == [1])

        // Normalize writes exactly the resolved depths back onto headings.
        CollectionOutline.normalize([h1, d1, h2, d2, h3, h4, orphan, preHeadingDoc])
        #expect(h1.level == 1)
        #expect(h2.level == 2)
        #expect(h3.level == 3)
        #expect(h4.level == 1)
        #expect(orphan.level == 2)
        #expect(preHeadingDoc.level == 1)   // non-headings untouched
    }

    @Test("Outline: sectionRange owns the heading plus everything until a same-or-shallower heading; canIndent/canOutdent enforce the invariants")
    func outlineSectionRangesAndIndentPredicates() {
        // 0:H1 "Part I"  1:doc  2:H2  3:doc  4:H2  5:doc  6:H1 "Part II"  7:doc
        let entries = [
            outlineEntry(kind: .heading, level: 1, order: 0),
            outlineEntry(kind: .document, order: 1),
            outlineEntry(kind: .heading, level: 2, order: 2),
            outlineEntry(kind: .document, order: 3),
            outlineEntry(kind: .heading, level: 2, order: 4),
            outlineEntry(kind: .document, order: 5),
            outlineEntry(kind: .heading, level: 1, order: 6),
            outlineEntry(kind: .document, order: 7),
        ]
        let items = CollectionOutline.linearize(entries)

        // Part I owns itself + everything until Part II (same level).
        #expect(CollectionOutline.sectionRange(of: 0, in: items) == 0..<6)
        // The first H2 owns itself + its doc, stopping at the sibling H2.
        #expect(CollectionOutline.sectionRange(of: 2, in: items) == 2..<4)
        // The second H2 stops at the shallower Part II.
        #expect(CollectionOutline.sectionRange(of: 4, in: items) == 4..<6)
        // The trailing section runs to the end.
        #expect(CollectionOutline.sectionRange(of: 6, in: items) == 6..<8)
        // A non-heading index degenerates to a single-item range.
        #expect(CollectionOutline.sectionRange(of: 1, in: items) == 1..<2)

        // Indent: the first heading never can (no parent); the first H2 can't go to 3
        // (its predecessor is only level 1 — orphan jump); its level-2 sibling can (its
        // predecessor is level 2); Part II (level 1 after a level-2 heading) can indent to 2.
        #expect(!CollectionOutline.canIndent(0, in: items))     // first heading: no parent
        #expect(!CollectionOutline.canIndent(2, in: items))     // 2 → 3 needs prev heading >= 2; H1 is 1
        #expect(CollectionOutline.canIndent(4, in: items))      // sibling H2 → 3 (prev H2 is 2)
        #expect(CollectionOutline.canIndent(6, in: items))      // Part II 1 → 2 (prev level 2 >= 1)
        #expect(!CollectionOutline.canIndent(1, in: items))     // non-heading

        // A max-level heading can't indent even with a deep predecessor.
        let deep = CollectionOutline.linearize([
            outlineEntry(kind: .heading, level: 1, order: 0),
            outlineEntry(kind: .heading, level: 2, order: 1),
            outlineEntry(kind: .heading, level: 3, order: 2),
            outlineEntry(kind: .heading, level: 3, order: 3),
        ])
        #expect(!CollectionOutline.canIndent(3, in: deep))      // 3 is the cap
        #expect(CollectionOutline.canIndent(2, in: deep) == false) // 3 is the cap
        #expect(CollectionOutline.canIndent(1, in: deep) == false) // 2→3 needs prev >= 2; prev is 1

        // Outdent: any heading deeper than 1; never level-1 headings or non-headings.
        #expect(CollectionOutline.canOutdent(2, in: items))
        #expect(CollectionOutline.canOutdent(4, in: items))
        #expect(!CollectionOutline.canOutdent(0, in: items))
        #expect(!CollectionOutline.canOutdent(6, in: items))
        #expect(!CollectionOutline.canOutdent(1, in: items))
    }

    @Test("Outline: ancestor body-depth cascade — a deeper heading's override shadows a shallower ancestor's; a heading without one inherits; siblings reset")
    func outlineAncestorDepthCascade() {
        // 0:H1(index)  1:doc  2:H2(full)  3:doc  4:H2(nil)  5:doc  6:H1(nil)  7:doc
        let refs: [CollectionOutline.StructuralRef] = [
            .init(isHeading: true,  level: 1, bodyDepthOverride: "index"),
            .init(isHeading: false, level: 1, bodyDepthOverride: nil),
            .init(isHeading: true,  level: 2, bodyDepthOverride: "full"),
            .init(isHeading: false, level: 1, bodyDepthOverride: nil),
            .init(isHeading: true,  level: 2, bodyDepthOverride: nil),
            .init(isHeading: false, level: 1, bodyDepthOverride: nil),
            .init(isHeading: true,  level: 1, bodyDepthOverride: nil),
            .init(isHeading: false, level: 1, bodyDepthOverride: nil),
        ]
        let overrides = CollectionOutline.sectionBodyDepthOverrides(refs)
        #expect(overrides[1] == "index")   // under H1(index)
        #expect(overrides[3] == "full")    // level-2 override beats the level-1 ancestor
        #expect(overrides[5] == "index")   // sibling H2 without one inherits the ancestor's
        #expect(overrides[7] == nil)       // new level-1 section resets everything

        // All-level-1 collections behave exactly like the Phase 3c flat rule: a nil
        // override on the nearest heading resets the section (no sibling inheritance).
        let flat: [CollectionOutline.StructuralRef] = [
            .init(isHeading: true,  level: 1, bodyDepthOverride: "index"),
            .init(isHeading: false, level: 1, bodyDepthOverride: nil),
            .init(isHeading: true,  level: 1, bodyDepthOverride: nil),
            .init(isHeading: false, level: 1, bodyDepthOverride: nil),
        ]
        let flatOverrides = CollectionOutline.sectionBodyDepthOverrides(flat)
        #expect(flatOverrides == ["index", "index", nil, nil])

        // Entries before any heading have no section override.
        let preamble: [CollectionOutline.StructuralRef] = [
            .init(isHeading: false, level: 1, bodyDepthOverride: nil),
            .init(isHeading: true,  level: 1, bodyDepthOverride: "index"),
        ]
        #expect(CollectionOutline.sectionBodyDepthOverrides(preamble)[0] == nil)
    }

    @Test("Resolver + outline: a nested section's documents inherit the nearest ancestor override; a synced out-of-range level clamps instead of corrupting")
    @MainActor
    func resolverNestedDepthCascade() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let coll = Collection(name: "Nested")
        coll.defaultBodyDepth = "full"
        context.insert(coll)

        let h1 = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        h1.entryKind = .heading
        h1.text = "Part I"
        h1.bodyDepthOverride = "index"

        let h2 = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 1)
        h2.entryKind = .heading
        h2.text = "Subsection"
        h2.level = 2                       // no override: inherits Part I's "index"
        let d1 = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "nestvol", sortOrder: 2)

        let h3 = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 3)
        h3.entryKind = .heading
        h3.text = "Deep dive"
        h3.level = 42                      // synced junk: clamps (2+1 = 3), never corrupts
        h3.bodyDepthOverride = "summaryOnly"
        let d2 = CollectionEntry(collectionId: coll.id, documentId: "d2", volumeId: "nestvol", sortOrder: 4)

        let entries = [h1, h2, d1, h3, d2]
        for e in entries { context.insert(e) }
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let items = try await resolver.resolve(collection: coll, entries: entries,
                                               allNotes: [], purpose: .preview)
        let docs = items.documents
        try #require(docs.count == 2)
        #expect(docs[0].bodyDepth == .index)         // inherited from the level-1 ancestor
        #expect(docs[1].bodyDepth == .summaryOnly)   // the deeper heading's own override wins
    }

    // MARK: - NativeCollectionFormat v2 tests (Authoring Phase 4)

    @Test("NativeFormat v2: front matter and heading levels survive export → import; a v1 file leaves the defaults untouched")
    func nativeV2RoundTrip() throws {
        let source = try ModelContainer.makeTestContainer()
        let sourceCtx = ModelContext(source)

        let coll = Collection(name: "Framed", note: "One-liner.")
        coll.subtitle = "Documents and Commentary"
        coll.authorLine = "A. Historian"
        coll.introductionText = "Why these cables matter."
        coll.introductionRichText = Data("{\\rtf1 intro}".utf8)
        coll.includeColophon = true
        coll.includeProjectProvenance = true
        sourceCtx.insert(coll)

        let h1 = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        h1.entryKind = .heading
        h1.text = "Part I"
        h1.collection = coll
        let h2 = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 1)
        h2.entryKind = .heading
        h2.text = "Subsection"
        h2.level = 2
        h2.collection = coll
        let d1 = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "v14", sortOrder: 2)
        d1.collection = coll
        sourceCtx.insert(h1); sourceCtx.insert(h2); sourceCtx.insert(d1)
        try sourceCtx.save()

        let file = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        #expect(file.formatVersion == 2)
        #expect(file.minimumReaderVersion == 1)   // levels/front matter degrade, never raise

        let data = try NativeCollectionSerializer.encode(file)
        let dest = try ModelContainer.makeTestContainer()
        let destCtx = ModelContext(dest)
        let imported = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(data), into: destCtx)
        try destCtx.save()

        #expect(imported.subtitle == "Documents and Commentary")
        #expect(imported.authorLine == "A. Historian")
        #expect(imported.introductionText == "Why these cables matter.")
        #expect(imported.introductionRichText == Data("{\\rtf1 intro}".utf8))
        #expect(imported.includeColophon == true)
        #expect(imported.includeProjectProvenance == true)
        let entries = (imported.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        try #require(entries.count == 3)
        #expect(entries[0].level == 1)
        #expect(entries[1].level == 2)   // the nested heading survived

        // A v1 file (no v2 keys at all) reconstructs today's defaults.
        let v1JSON = Data(#"{"format":"fruscollection","formatVersion":1,"name":"Old","composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation","applyHighlights":false,"includeNotes":true,"includeWordCloud":false},"entries":[{"kind":"heading","text":"Part I"}]}"#.utf8)
        let old = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(v1JSON), into: destCtx)
        #expect(old.subtitle == nil)
        #expect(old.authorLine == nil)
        #expect(old.introductionText == nil)
        #expect(old.introductionRichText == nil)
        #expect(old.includeColophon == false)
        #expect(old.includeProjectProvenance == false)
        #expect((old.documentEntries ?? []).first?.level == 1)
    }

    @Test("NativeFormat v2 write-minimum: a collection using no v2 feature emits formatVersion 1 with no v2 keys — byte-identical to a pre-Phase-4 file")
    func nativeV2WriteMinimum() throws {
        let container = try ModelContainer.makeTestContainer()
        let ctx = ModelContext(container)

        // Structure and composition, but nothing Phase 4 added: level-1 headings only,
        // no front matter, colophon off (all the defaults).
        let coll = Collection(name: "Flat", note: "Plain.")
        coll.defaultBodyDepth = "summaryOnly"
        ctx.insert(coll)
        let h = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        h.entryKind = .heading
        h.text = "Part I"
        h.bodyDepthOverride = "index"
        h.collection = coll
        let d = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "v14", sortOrder: 1)
        d.collection = coll
        ctx.insert(h); ctx.insert(d)
        try ctx.save()

        let file = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        #expect(file.formatVersion == 1)          // write-minimum, computed from content
        #expect(file.minimumReaderVersion == nil)

        let data = try NativeCollectionSerializer.encode(file)
        let json = String(decoding: data, as: UTF8.self)
        for v2Key in ["minimumReaderVersion", "subtitle", "authorLine",
                      "introductionText", "introductionRichText", "includeColophon",
                      "includeProjectProvenance", "level",
                      // Phase 5 optional keys — absent from a write-minimum file.
                      "includeFootnotes", "includeSourceNote",
                      "includeHeadnote", "headnoteSummaryId",
                      // Phase 5 excerpt anchors — likewise absent.
                      "excerptStart", "excerptEnd",
                      "excerptRenderingVersion", "excerptColorTag",
                      // Phase 5 per-entry overrides — likewise absent…
                      "applyHighlightsOverride", "includeNotesOverride",
                      "includeSourceNoteOverride", "includeFootnotesOverride",
                      "summaryPromptIdOverride", "includeRelatedDocuments",
                      // Phase 6 generated-block key — likewise absent.
                      "generatedBlockType",
                      // L58's keys — a collection's own facts, a document's date line and headnote, a
                      // section's headnote default — likewise absent where nothing sets them.
                      "citationStyle", "opening", "labels", "dateLine", "headnote", "headnoteDefault",
                      // …and selectedHighlightIds NEVER serializes, in any file.
                      "selectedHighlightIds"] {
            #expect(!json.contains("\"\(v2Key)\""), "write-minimum file must not carry '\(v2Key)'")
        }

        // Byte-identity: a pre-Phase-4 serializer would have encoded exactly this DTO —
        // the v1 fields only, formatVersion 1 (the sorted-keys encoder omits every nil
        // v2 key, so the key set — and therefore the bytes — match the old struct's).
        let prePhase4 = FRUSCollectionFile(
            format: "fruscollection",
            formatVersion: 1,
            name: "Flat",
            note: "Plain.",
            composition: .init(defaultBodyDepth: "summaryOnly", footnoteStyle: "all",
                               tocStyle: "citation", applyHighlights: false,
                               includeNotes: true, includeWordCloud: false),
            entries: [
                .init(kind: "heading", documentId: nil, volumeId: nil,
                      bodyDepthOverride: "index", text: "Part I", richText: nil, notes: nil),
                .init(kind: "document", documentId: "d1", volumeId: "v14",
                      bodyDepthOverride: nil, text: nil, richText: nil, notes: nil),
            ])
        #expect(data == (try NativeCollectionSerializer.encode(prePhase4)))

        // Flipping any single v2 feature flips the file to v2.
        coll.includeColophon = true
        let v2 = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        #expect(v2.formatVersion == 2)
        #expect(v2.minimumReaderVersion == 1)
        coll.includeColophon = false
        h.level = 2   // orphan first heading: resolves to 1, so still NOT a v2 feature
        let stillV1 = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        #expect(stillV1.formatVersion == 1)
    }

    @Test("NativeFormat v2 tolerant reader: unknown keys are ignored and unknown entry kinds are skipped, never misdecoded")
    func nativeV2ForwardCompat() throws {
        // A hypothetical v3 writer: unknown top-level key, unknown per-entry key, an
        // unknown entry kind — and minimumReaderVersion 1 because it is all degradable.
        let v3JSON = Data("""
        {"format":"fruscollection","formatVersion":3,"minimumReaderVersion":1,
         "name":"Future","futureTopLevelKey":{"nested":true},
         "composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation",
                        "applyHighlights":false,"includeNotes":true,"includeWordCloud":false},
         "entries":[
           {"kind":"heading","text":"Part I","level":2,"futureEntryKey":7},
           {"kind":"hologram","documentId":"d9","volumeId":"v9"},
           {"kind":"document","documentId":"d1","volumeId":"v14"}
         ]}
        """.utf8)

        let file = try NativeCollectionSerializer.decode(v3JSON)   // accepted: 1 <= 2
        let container = try ModelContainer.makeTestContainer()
        let ctx = ModelContext(container)
        let imported = NativeCollectionSerializer.apply(file, into: ctx)
        try ctx.save()

        let entries = (imported.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        try #require(entries.count == 2)                     // the hologram was skipped
        #expect(entries[0].entryKind == .heading)
        #expect(entries[0].text == "Part I")
        // Import clamps the stored level defensively; here the first heading keeps its
        // file value (2 is within 1...3 — read-time orphan correction is the outline's job).
        #expect(entries[0].level == 2)
        #expect(entries[1].entryKind == .document)
        #expect(entries[1].documentId == "d1")

        // An out-of-range level in a file clamps on import.
        let clampJSON = Data(#"{"format":"fruscollection","formatVersion":2,"minimumReaderVersion":1,"name":"Clamp","composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation","applyHighlights":false,"includeNotes":true,"includeWordCloud":false},"entries":[{"kind":"heading","text":"Deep","level":99}]}"#.utf8)
        let clamped = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(clampJSON), into: ctx)
        #expect((clamped.documentEntries ?? []).first?.level == 3)
    }

    @Test("NativeFormat v2: minimumReaderVersion gates decoding — a required-3 file rejects; formatVersion 3 with floor 1 accepts; legacy formatVersion-only files keep their gate")
    func nativeV2MinimumReaderVersion() throws {
        let composition = #""composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation","applyHighlights":false,"includeNotes":true,"includeWordCloud":false}"#

        // A file that *requires* a version-3 reader rejects, whatever its formatVersion.
        let requires3 = Data(#"{"format":"fruscollection","formatVersion":3,"minimumReaderVersion":3,"name":"x",\#(composition),"entries":[]}"#.utf8)
        #expect(throws: NativeCollectionError.self) {
            try NativeCollectionSerializer.decode(requires3)
        }

        // A newer file whose features degrade (floor 1) accepts.
        let degradable3 = Data(#"{"format":"fruscollection","formatVersion":3,"minimumReaderVersion":1,"name":"x",\#(composition),"entries":[]}"#.utf8)
        #expect(try NativeCollectionSerializer.decode(degradable3).formatVersion == 3)

        // No minimumReaderVersion: formatVersion is the gate (v1 semantics preserved) —
        // 2 accepts (defaulted floor 2 <= 2), 3 rejects.
        let bare2 = Data(#"{"format":"fruscollection","formatVersion":2,"name":"x",\#(composition),"entries":[]}"#.utf8)
        #expect(try NativeCollectionSerializer.decode(bare2).minimumReaderVersion == nil)
        let bare3 = Data(#"{"format":"fruscollection","formatVersion":3,"name":"x",\#(composition),"entries":[]}"#.utf8)
        #expect(throws: NativeCollectionError.self) {
            try NativeCollectionSerializer.decode(bare3)
        }
    }

    // MARK: - The published write-minimum (W-19 row L-1)

    /// The exact bytes published as the write-minimum in `Docs/Agentic-Analysis-Guide.md` §15.
    ///
    /// Kept verbatim rather than built from the DTO on purpose: the point of the spec is that an
    /// outside writer with no Swift can produce a file this app opens, so the test has to start
    /// from text, the way that writer does. If the guide's example and this literal ever diverge,
    /// the promise the guide makes is no longer the promise the app keeps.
    private static let publishedWriteMinimum = Data("""
    {
      "format": "fruscollection",
      "formatVersion": 1,
      "name": "Escalation rhetoric — round 1",
      "composition": {
        "defaultBodyDepth": "full",
        "footnoteStyle": "all",
        "tocStyle": "citation",
        "applyHighlights": false,
        "includeNotes": true,
        "includeWordCloud": false
      },
      "entries": [
        { "kind": "heading", "text": "Strong candidates" },
        { "kind": "document", "volumeId": "frus1961-63v11", "documentId": "d1" },
        { "kind": "document", "volumeId": "frus1964-68v32", "documentId": "d17" }
      ]
    }
    """.utf8)

    @Test("The guide's published write-minimum decodes and imports, with no key the spec omits")
    func publishedWriteMinimumConforms() throws {
        let file = try NativeCollectionSerializer.decode(Self.publishedWriteMinimum)
        #expect(file.name == "Escalation rhetoric — round 1")
        #expect(file.minimumReaderVersion == nil, "the minimum carries no floor; formatVersion is the gate")

        let container = try ModelContainer.makeTestContainer()
        let ctx = ModelContext(container)
        let imported = NativeCollectionSerializer.apply(file, into: ctx)
        try ctx.save()

        let entries = (imported.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        try #require(entries.count == 3)
        #expect(entries[0].entryKind == .heading)
        #expect(entries[1].documentId == "d1")
        #expect(entries[2].volumeId == "frus1964-68v32")
    }

    @Test("The guide's §15 example and this fixture are the same file")
    func publishedExampleMatchesTheGuide() throws {
        // The doc comment above promises the literal and the guide agree. Discipline is not a
        // mechanism, so this checks it: pull the first JSON block out of §15 and require it to
        // decode to the same value. An editor improving the guide's prose cannot silently move
        // the spec away from what the app accepts.
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let guideURL = root.appendingPathComponent("Docs/Agentic-Analysis-Guide.md")
        let guide = try String(contentsOf: guideURL, encoding: .utf8)

        let section = try #require(guide.range(of: "### 15.1 The write-minimum"),
                                   "the guide lost §15.1")
        let after = guide[section.upperBound...]
        let open = try #require(after.range(of: "```json\n"), "§15.1 lost its JSON block")
        let rest = after[open.upperBound...]
        let close = try #require(rest.range(of: "\n```"), "§15.1's JSON block is unterminated")
        let published = Data(rest[..<close.lowerBound].utf8)

        let fromGuide = try NativeCollectionSerializer.decode(published)
        let fromFixture = try NativeCollectionSerializer.decode(Self.publishedWriteMinimum)
        #expect(fromGuide == fromFixture,
                "the guide publishes a different file from the one this suite proves opens")
    }

    @Test("The guide's §15.1a example opens: a reading round's findings travel as prose, a note, an excerpt and a generated block")
    func publishedFindingsExampleOpens() throws {
        // Guide v1.29 (2026-10-14) publishes a second example in §15.1a: the file a reading round
        // hands the historian, carrying its findings and not only its list. Like §15.1's, it is a
        // promise that an outside writer's bytes open here, so the test starts from the guide's
        // text and imports it. Unlike §15.1's, it has no literal twin: what the test pins is the
        // shape (five kinds, in order; a note recreated on the document; the excerpt's text; the
        // generated block's type; the title page), which is what the guide says each part becomes.
        // Decision 9 of the 2026-10-11 plan of record: a pin on language is a reminder, so an
        // edit to the example moves this test with it, with the reason here. L58 (Guide v1.52): the
        // document carries a headnote as its text, which the import makes a draft of its own, named by the
        // run; and a Note on the Text follows the Sources & Archives block, so the entries are six.
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let guideURL = root.appendingPathComponent("Docs/Agentic-Analysis-Guide.md")
        let guide = try String(contentsOf: guideURL, encoding: .utf8)

        let section = try #require(guide.range(of: "### 15.1a The findings in the file"),
                                   "the guide lost §15.1a")
        let after = guide[section.upperBound...]
        let open = try #require(after.range(of: "```json\n"), "§15.1a lost its JSON block")
        let rest = after[open.upperBound...]
        let close = try #require(rest.range(of: "\n```"), "§15.1a's JSON block is unterminated")
        let published = Data(rest[..<close.lowerBound].utf8)

        let file = try NativeCollectionSerializer.decode(published)
        #expect(file.formatVersion == 2, "an excerpt or a generated block makes the file version 2")
        #expect(file.minimumReaderVersion == 1, "every feature in it degrades, so the floor stays 1")
        #expect(file.authorLine != nil && file.introductionText != nil,
                "the title page carries the run and the bottom line")

        let container = try ModelContainer.makeTestContainer()
        let ctx = ModelContext(container)
        let imported = NativeCollectionSerializer.apply(file, into: ctx)
        try ctx.save()

        let entries = (imported.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        try #require(entries.count == 6)
        #expect(entries.map(\.entryKind) == [.heading, .prose, .document, .excerpt, .generated, .generated])
        #expect(entries[1].text?.isEmpty == false, "the prose block carries the section's finding")
        #expect(entries[2].selectedNoteIds.count == 1,
                "the document's one note is recreated as a research note on import")
        #expect(entries[3].documentId == entries[2].documentId
                && entries[3].text?.isEmpty == false,
                "the excerpt names the document it quotes and carries the passage")
        #expect(entries[4].generatedBlockType == CollectionGeneratedBlockType.archivalSources.rawValue,
                "the apparatus block is the one the bottom line's second paragraph rests on")
        #expect(entries[5].generatedBlockType == CollectionGeneratedBlockType.noteOnTheText.rawValue,
                "the Note on the Text closes the round, and says whose headnote it is")
        #expect(imported.authorLine == file.authorLine)
        #expect(imported.introductionText == file.introductionText)
        // The headnote the file carries is a draft of the import's own, the run named as its writer.
        let headnoteId = try #require(entries[2].headnoteSummaryId, "the document's headnote did not import")
        let headnote = try #require(try ctx.fetch(FetchDescriptor<GeneratedSummary>(
            predicate: #Predicate { $0.id == headnoteId })).first)
        #expect(headnote.isHeadnoteDraft && headnote.authorship == .userWritten)
        #expect(headnote.writerName == "Agent run, round 2, 2026-10-14")
        #expect(entries[2].includeHeadnote == true)
    }

    @Test("An agent may add a generator key: unknown top-level keys are free, and the app does not preserve them")
    func generatorKeyIsFreeAndNotPreserved() throws {
        // §15 tells agents they may stamp provenance with a `generator` key. That costs no format
        // change — the DTO has no such property and synthesized decoding never enumerates the
        // container — so this pins the tolerance the guide relies on.
        let stamped = Data("""
        {"format":"fruscollection","formatVersion":1,"name":"Stamped",
         "generator":"some-agent/1.0",
         "composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation",
                        "applyHighlights":false,"includeNotes":true,"includeWordCloud":false},
         "entries":[{"kind":"document","volumeId":"v1","documentId":"d1"}]}
        """.utf8)
        let file = try NativeCollectionSerializer.decode(stamped)
        #expect(file.name == "Stamped")

        // And it is dropped on re-export, which the guide states rather than hides: a file the app
        // wrote was not written by that agent, so carrying the stamp forward would be a false claim.
        let reEncoded = try NativeCollectionSerializer.encode(file)
        let text = String(decoding: reEncoded, as: UTF8.self)
        #expect(!text.contains("generator"), "a re-export must not claim agent provenance it lacks")
    }

    @Test("The write-minimum's one unenforced constraint: a document entry missing its ids imports and then resolves to nothing")
    func documentEntryWithoutIdsIsAcceptedThenIgnored() throws {
        // §15 states this as a MUST because the app does not enforce it. The file opens, the
        // editor shows a populated collection, and every export is empty — the worst shape of
        // failure for an agent-written file, so the spec has to name it and the test has to prove
        // the app really is silent.
        let missingIds = Data("""
        {"format":"fruscollection","formatVersion":1,"name":"Broken",
         "composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation",
                        "applyHighlights":false,"includeNotes":true,"includeWordCloud":false},
         "entries":[{"kind":"document"},{"kind":"document","volumeId":"v1"}]}
        """.utf8)
        let container = try ModelContainer.makeTestContainer()
        let ctx = ModelContext(container)
        let imported = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(missingIds), into: ctx)
        try ctx.save()

        let entries = (imported.documentEntries ?? [])
        #expect(entries.count == 2, "both entries import — nothing rejects them")
        #expect(entries.allSatisfy { $0.documentId.isEmpty || $0.volumeId.isEmpty },
                "and both carry an empty id, which every resolver filters out downstream")
    }

    @Test("Front matter defaults: a new collection carries no front matter and no colophon (pre-Phase-4 behavior)")
    func frontMatterDefaults() {
        let collection = Collection(name: "Defaults")
        #expect(collection.subtitle == nil)
        #expect(collection.authorLine == nil)
        #expect(collection.introductionText == nil)
        #expect(collection.introductionRichText == nil)
        #expect(collection.includeColophon == false)
        #expect(collection.includeProjectProvenance == false)
        let entry = CollectionEntry(collectionId: collection.id, documentId: "d1",
                                    volumeId: "v1", sortOrder: 0)
        #expect(entry.level == 1)
    }

    // MARK: - Footnote pair + headnotes (Authoring Phase 5)

    @Test("Footnote pair derivation: a nil pair derives each legacy tri-state value exactly; unknown raw values fall back like .all")
    func footnotePairDerivation() {
        // The mapping contract: all→(true,false), sourceNoteOnly→(false,true),
        // none→(false,false) — an untouched collection composes exactly as before.
        let cases: [(style: String, footnotes: Bool, sourceNote: Bool)] = [
            ("all",            true,  false),
            ("sourceNoteOnly", false, true),
            ("none",           false, false),
            ("garbage",        true,  false),   // unknown raw → the legacy `?? .all` fallback
        ]
        for c in cases {
            let coll = Collection(name: "Derive-\(c.style)")
            coll.footnoteStyle = c.style
            #expect(coll.includeFootnotes == nil)      // untouched: pair stays nil
            #expect(coll.includeSourceNote == nil)
            #expect(coll.effectiveIncludeFootnotes == c.footnotes,
                    "style \(c.style) should derive includeFootnotes=\(c.footnotes)")
            #expect(coll.effectiveIncludeSourceNote == c.sourceNote,
                    "style \(c.style) should derive includeSourceNote=\(c.sourceNote)")
        }
    }

    @Test("Footnote pair end-to-end: the resolver's options carry the derived pair for every legacy style, and an explicit pair overrides")
    @MainActor
    func footnotePairResolutionOptions() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let resolver = CollectionContentResolver(appState: AppState(), modelContext: context)

        let coll = Collection(name: "Options")
        for (style, footnotes, sourceNote) in [("all", true, false),
                                               ("sourceNoteOnly", false, true),
                                               ("none", false, false)] {
            coll.footnoteStyle = style
            coll.includeFootnotes = nil
            coll.includeSourceNote = nil
            let options = resolver.resolutionOptions(for: coll)
            #expect(options.includeFootnotes == footnotes, "style \(style)")
            #expect(options.includeSourceNote == sourceNote, "style \(style)")
        }

        // The previously inexpressible combination: footnotes AND the source note.
        coll.effectiveIncludeFootnotes = true
        coll.effectiveIncludeSourceNote = true
        let both = resolver.resolutionOptions(for: coll)
        #expect(both.includeFootnotes == true)
        #expect(both.includeSourceNote == true)
    }

    @Test("Footnote pair setters: writes freeze both Bools and keep a best-fit legacy footnoteStyle for old readers; (true,true) writes 'all'")
    func footnotePairWriteThrough() {
        // Toggling one flag must freeze the OTHER's currently-derived value first —
        // otherwise rewriting footnoteStyle would silently flip the untouched flag.
        let coll = Collection(name: "Freeze")
        coll.footnoteStyle = "sourceNoteOnly"          // derived pair: (false, true)
        coll.effectiveIncludeFootnotes = true          // user turns footnotes ON
        #expect(coll.includeFootnotes == true)
        #expect(coll.includeSourceNote == true)        // frozen, not re-derived from "all"
        #expect(coll.effectiveIncludeSourceNote == true)
        // (true, true) is inexpressible in the tri-state: best fit writes "all".
        #expect(coll.footnoteStyle == "all")

        // Each expressible pair round-trips to its exact legacy raw value.
        coll.effectiveIncludeSourceNote = false        // (true, false)
        #expect(coll.footnoteStyle == "all")
        coll.effectiveIncludeFootnotes = false         // (false, false)
        #expect(coll.footnoteStyle == "none")
        coll.effectiveIncludeSourceNote = true         // (false, true)
        #expect(coll.footnoteStyle == "sourceNoteOnly")
    }

    @Test("Resolver headnote: chosen summary id wins; nil id prefers the collection prompt's summary; nothing stored keeps a nil headnote (never generates)")
    @MainActor
    func resolverHeadnoteResolution() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let promptId = UUID()
        let coll = Collection(name: "Headnotes")
        coll.summaryPromptId = promptId
        context.insert(coll)

        let entry = CollectionEntry(collectionId: coll.id, documentId: "d1",
                                    volumeId: "hnvol", sortOrder: 0)
        entry.includeHeadnote = true
        context.insert(entry)
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)

        // Nothing stored: the headnote request travels, the text stays nil — headnote
        // resolution never generates, in either purpose.
        let missing = try await resolver.resolve(collection: coll, entries: [entry],
                                                 allNotes: [], purpose: .preview)
        let missingDoc = try #require(docPayload(missing[0]))
        #expect(missingDoc.includeHeadnote == true)
        #expect(missingDoc.headnoteText == nil)

        // Two stored summaries: with a nil pick, the collection's prompt is preferred.
        let other = GeneratedSummary(documentId: "d1", volumeId: "hnvol",
                                     promptId: UUID(), responseText: "Other prompt summary.")
        let preferred = GeneratedSummary(documentId: "d1", volumeId: "hnvol",
                                         promptId: promptId, responseText: "Preferred prompt summary.")
        context.insert(other)
        context.insert(preferred)
        try context.save()
        let auto = try await resolver.resolve(collection: coll, entries: [entry],
                                              allNotes: [], purpose: .preview)
        #expect(try #require(docPayload(auto[0])).headnoteText == "Preferred prompt summary.")

        // An explicit pick wins over the prompt preference.
        entry.headnoteSummaryId = other.id
        let chosen = try await resolver.resolve(collection: coll, entries: [entry],
                                                allNotes: [], purpose: .preview)
        #expect(try #require(docPayload(chosen[0])).headnoteText == "Other prompt summary.")

        // A dangling pick (deleted summary) falls back rather than dropping the headnote.
        entry.headnoteSummaryId = UUID()
        let dangling = try await resolver.resolve(collection: coll, entries: [entry],
                                                  allNotes: [], purpose: .preview)
        #expect(try #require(docPayload(dangling[0])).headnoteText == "Preferred prompt summary.")

        // An entry that never asked for a headnote carries neither flag nor text.
        entry.includeHeadnote = false
        let off = try await resolver.resolve(collection: coll, entries: [entry],
                                             allNotes: [], purpose: .preview)
        let offDoc = try #require(docPayload(off[0]))
        #expect(offDoc.includeHeadnote == false)
        #expect(offDoc.headnoteText == nil)
    }

    /// R2b's finding, taken by L34: the store returns a document's summaries oldest first, and the
    /// resolver took the first, where the document's rail shows the newest (`GeneratedSummary.ranksAbove`).
    @Test("Resolver: with no summary chosen, a headnote and a document at summary depth print the newest stored summary, as the rail shows it (L34)")
    @MainActor
    func resolverTakesTheNewestSummary() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()
        let promptId = UUID()
        let coll = Collection(name: "Newest")
        context.insert(coll)
        let entry = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "nwvol", sortOrder: 0)
        entry.includeHeadnote = true
        context.insert(entry)
        // Inserted oldest first, each saved before the next, as summaries are made one at a time.
        let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
        for (day, text) in ["The oldest summary.", "A later summary.", "The newest summary."].enumerated() {
            let summary = GeneratedSummary(documentId: "d1", volumeId: "nwvol", promptId: promptId, responseText: text)
            summary.createdAt = start.addingTimeInterval(Double(day) * 86_400)
            context.insert(summary)
            try context.save()
        }
        let resolver = CollectionContentResolver(appState: appState, modelContext: context)

        // No prompt named: the headnote falls back to the newest of all.
        let headnote = try await resolver.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .preview)
        #expect(try #require(docPayload(headnote[0])).headnoteText == "The newest summary.")

        // Under the collection's prompt, at summary depth: the preview prints the newest stored under it.
        coll.summaryPromptId = promptId
        coll.defaultBodyDepth = CollectionBodyDepth.summaryOnly.rawValue
        entry.includeHeadnote = false
        let body = try await resolver.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .preview)
        #expect(try #require(docPayload(body[0])).summaryText == "The newest summary.")
    }

    @Test("Headnote provenance: the attribution label honors authorship, and the resolver threads it to the export document")
    @MainActor
    func headnoteProvenance() async throws {
        // The caption names the writer (L58; decision 194), where until L58 it was worded for the device's user
        // ("edited by you", the third review's J8): Apple Intelligence keeps its name, an edit names the person and
        // the model's draft, a person's own headnote names them, and one that names nobody carries no caption.
        #expect(CollectionAIAttribution.headnoteLabel(writer: .appleIntelligence, label: "Headnote")?
            .contains("Apple Intelligence") == true)
        #expect(CollectionAIAttribution.headnoteLabel(writer: .personFromDraft(name: "Jane Doe"), label: "Headnote")
                == "Headnote by Jane Doe, from a draft by Apple Intelligence")
        #expect(CollectionAIAttribution.headnoteLabel(writer: .person(name: "Jane Doe"), label: "Headnote")
                == "Headnote by Jane Doe")
        #expect(CollectionAIAttribution.headnoteLabel(writer: .person(name: nil), label: "Headnote") == nil)
        #expect(CollectionAIAttribution.headnoteLabel(writer: .personFromDraft(name: nil), label: "Headnote")?
            .contains("you") == false, "never you (J8)")

        // The resolver carries the pointed summary's authorship onto the export document, so the
        // renderers can suppress the AI attribution for a user-written headnote.
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()
        let coll = Collection(name: "Prov")
        context.insert(coll)
        let entry = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "pvol", sortOrder: 0)
        entry.includeHeadnote = true
        context.insert(entry)
        let userSummary = GeneratedSummary(documentId: "d1", volumeId: "pvol", promptId: UUID(),
                                           responseText: "A key takeaway I wrote.", authorship: .userWritten)
        context.insert(userSummary)
        entry.headnoteSummaryId = userSummary.id
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let items = try await resolver.resolve(collection: coll, entries: [entry],
                                               allNotes: [], purpose: .preview)
        let doc = try #require(docPayload(items[0]))
        #expect(doc.headnoteText == "A key takeaway I wrote.")
        #expect(doc.headnoteAuthorship == .userWritten)
    }

    @Test("Legacy summary with a NULL authorship column (a row persisted before the field existed, or CloudKit-synced) reads back as .aiGenerated instead of trapping — guards the SwiftData optional-enum migration fix")
    @MainActor
    func legacyNilAuthorshipResolvesToAIGenerated() async throws {
        // Reproduces the crash a user hit on iPad: `Could not cast Optional<Any> to SummaryAuthorship`
        // at `GeneratedSummary.authorship.getter`. A non-optional enum property force-casts the NULL
        // that SwiftData reads for a pre-migration row. `authorship` is now optional, and every read
        // site coerces `nil` to `.aiGenerated`, so a legacy summary is attributed exactly as before.
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()
        let coll = Collection(name: "Legacy")
        context.insert(coll)
        let entry = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "lvol", sortOrder: 0)
        entry.includeHeadnote = true
        context.insert(entry)
        let legacy = GeneratedSummary(documentId: "d1", volumeId: "lvol", promptId: UUID(),
                                      responseText: "A pre-migration summary.")
        // Simulate a row whose `authorship` column is NULL (only possible now that the field is optional).
        legacy.authorship = nil
        context.insert(legacy)
        entry.headnoteSummaryId = legacy.id
        try context.save()

        // Reading `.authorship` on the NULL row must not trap; the resolver coerces it to the default.
        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let items = try await resolver.resolve(collection: coll, entries: [entry],
                                               allNotes: [], purpose: .preview)
        let doc = try #require(docPayload(items[0]))
        #expect(doc.headnoteText == "A pre-migration summary.")
        #expect(doc.headnoteAuthorship == .aiGenerated)
    }

    @Test("Headnote draft flag persists: a GeneratedSummary created with isHeadnoteDraft round-trips through SwiftData (guards the draft-isolation contract that keeps drafts out of the document's summary carousel)")
    func headnoteDraftFlagPersists() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let draft = GeneratedSummary(documentId: "d1", volumeId: "hvol", promptId: UUID(),
                                     responseText: "Private draft.", authorship: .aiGenerated,
                                     isHeadnoteDraft: true)
        context.insert(draft)
        let ordinary = GeneratedSummary(documentId: "d1", volumeId: "hvol", promptId: UUID(),
                                        responseText: "Ordinary summary.")
        context.insert(ordinary)
        try context.save()

        // Fetch back from a fresh context — the flag must survive persistence, or the entire
        // draft-isolation mechanism (carousel/picker/resolver-fallback exclusion) silently breaks.
        let fresh = ModelContext(container)
        let all = try fresh.fetch(FetchDescriptor<GeneratedSummary>())
        let savedDraft = try #require(all.first { $0.responseText == "Private draft." })
        let savedOrdinary = try #require(all.first { $0.responseText == "Ordinary summary." })
        #expect(savedDraft.isHeadnoteDraft == true)
        #expect(savedOrdinary.isHeadnoteDraft == false)
    }

    @Test("Body-depth chip label: the compact row pill uses the short form, distinct from the full control name")
    func bodyDepthChipLabel() {
        #expect(CollectionBodyDepth.full.chipLabel == "Full")
        #expect(CollectionBodyDepth.summaryOnly.chipLabel == "Summary")
        #expect(CollectionBodyDepth.index.chipLabel == "Index")
        // The chip label is deliberately briefer than the full display name ("Summary only").
        #expect(CollectionBodyDepth.summaryOnly.chipLabel != CollectionBodyDepth.summaryOnly.displayName)
    }

    @Test("Headnote chip resolution: an explicit per-entry override wins; a Default (nil) inherits the collection's defaultIncludeHeadnote")
    @MainActor
    func headnoteChipResolution() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let collOn = Collection(name: "On")
        collOn.defaultIncludeHeadnote = true
        context.insert(collOn)
        let collOff = Collection(name: "Off")
        collOff.defaultIncludeHeadnote = false
        context.insert(collOff)

        func entry(in coll: Collection, includeHeadnote: Bool?) -> CollectionEntry {
            let e = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "v1", sortOrder: 0)
            e.collection = coll   // set the relationship the resolver reads
            e.includeHeadnote = includeHeadnote
            context.insert(e)
            return e
        }
        // Explicit per-entry override wins over the collection default (both directions).
        #expect(collectionEntryHeadnoteIsResolvedOn(entry(in: collOff, includeHeadnote: true)) == true)
        #expect(collectionEntryHeadnoteIsResolvedOn(entry(in: collOn, includeHeadnote: false)) == false)
        // Default (nil) inherits the collection default — the resolution-aware chip behavior.
        #expect(collectionEntryHeadnoteIsResolvedOn(entry(in: collOn, includeHeadnote: nil)) == true)
        #expect(collectionEntryHeadnoteIsResolvedOn(entry(in: collOff, includeHeadnote: nil)) == false)
    }

    /// One template as decision 139's table states it (the plan of record from 2026-11-15, row L25), divided by L44 into
    /// its two steps (the Collections design's §4.3): the seven settings step 1 writes, decision 158's opening among them,
    /// and the apparatus suggested for it in step 2, each set with the Note on the Text.
    private struct ExpectedTemplate {
        let preset: CollectionPreset
        let opening: CollectionDocumentPlan.Opening
        let bodyDepth: CollectionBodyDepth
        let footnotes: Bool
        let sourceNote: Bool
        let notes: Bool
        let headnotes: Bool
        let highlights: Bool
        let wordCloud: Bool
        let toc: CollectionToCStyle
        let apparatus: Set<CollectionGeneratedBlockType>
    }

    /// Decision 139's six templates, in the grid's order, with decision 158's openings: the volume's heading leads in
    /// four, the citation in the two *Citations* templates.
    private static let expectedTemplates: [ExpectedTemplate] = [
        ExpectedTemplate(preset: .fullTextAsPrinted, opening: .volumeHeading, bodyDepth: .full, footnotes: true,
                         sourceNote: true, notes: false, headnotes: false, highlights: false, wordCloud: false,
                         toc: .citation, apparatus: [.bibliography, .archivalSources, .noteOnTheText]),
        ExpectedTemplate(preset: .fullTextWithAnnotations, opening: .volumeHeading, bodyDepth: .full, footnotes: false,
                         sourceNote: true, notes: true, headnotes: true, highlights: true, wordCloud: false,
                         toc: .headerAndDateline, apparatus: [.chronology, .personsIndex, .noteOnTheText]),
        ExpectedTemplate(preset: .summaries, opening: .volumeHeading, bodyDepth: .summaryOnly, footnotes: false,
                         sourceNote: false, notes: true, headnotes: false, highlights: false, wordCloud: true,
                         toc: .headerAndDateline, apparatus: [.chronology, .thematicIndex, .noteOnTheText]),
        ExpectedTemplate(preset: .citationsWithNotes, opening: .citation, bodyDepth: .index, footnotes: false,
                         sourceNote: false, notes: true, headnotes: false, highlights: false, wordCloud: false,
                         toc: .citation, apparatus: [.bibliography, .thematicIndex, .noteOnTheText]),
        ExpectedTemplate(preset: .citationsWithSourceNotes, opening: .citation, bodyDepth: .index, footnotes: false,
                         sourceNote: true, notes: false, headnotes: false, highlights: false, wordCloud: false,
                         toc: .citation, apparatus: [.archivalSources, .personsIndex, .noteOnTheText]),
        ExpectedTemplate(preset: .fullTextWithEverything, opening: .volumeHeading, bodyDepth: .full, footnotes: true,
                         sourceNote: true, notes: true, headnotes: true, highlights: true, wordCloud: true,
                         toc: .citation,
                         apparatus: [.bibliography, .chronology, .archivalSources, .personsIndex, .thematicIndex,
                                     .noteOnTheText])
    ]

    @Test("Step 1: each of the six templates writes decision 139's seven settings and nothing of step 2, and its card is in force on the collection it wrote")
    @MainActor
    func presetApply() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let coll = Collection(name: "Preset")
        context.insert(coll)
        // Step 2's two settings, set to what no template's suggestion holds together, so a template that wrote either
        // would show.
        coll.tocStyle = CollectionToCStyle.headerAndDateline.rawValue
        coll.includeWordCloud = true

        // The grid's order is the table's (L25).
        #expect(CollectionPreset.allCases == Self.expectedTemplates.map(\.preset))

        // Each template overwrites all seven, whatever the one before it wrote: the same collection takes all six in
        // turn, so a setting a template forgot to write would keep the last one's value.
        for expected in Self.expectedTemplates {
            let preset = expected.preset
            coll.applyDocuments(preset.documents)
            #expect(coll.opening == expected.opening.rawValue, "\(preset) opening")
            #expect(coll.defaultBodyDepth == expected.bodyDepth.rawValue, "\(preset) body depth")
            #expect(coll.effectiveIncludeFootnotes == expected.footnotes, "\(preset) footnotes")
            #expect(coll.effectiveIncludeSourceNote == expected.sourceNote, "\(preset) source note")
            #expect(coll.includeNotes == expected.notes, "\(preset) notes")
            #expect(coll.defaultIncludeHeadnote == expected.headnotes, "\(preset) headnotes")
            #expect(coll.applyHighlights == expected.highlights, "\(preset) highlights")
            // Choosing in step 1 does not change step 2 (decision 157).
            #expect(coll.tocStyle == CollectionToCStyle.headerAndDateline.rawValue, "\(preset) wrote the contents list")
            #expect(coll.includeWordCloud, "\(preset) wrote the word cloud")
            #expect(preset.suggestedApparatus == CollectionApparatusSettings(
                contentsStyle: expected.toc, wordCloud: expected.wordCloud, blocks: expected.apparatus),
                    "\(preset) suggested apparatus")
            #expect(preset.matches(coll), "\(preset) is not marked in force on the collection it just composed")
        }

        // A summary-only or citation-only template leaves highlights off: they draw only over a full body, so the
        // four's Briefing packet turned on a switch that did nothing (decision 139).
        for preset in CollectionPreset.allCases where preset.documents.bodyDepth != .full {
            #expect(preset.documents.highlights == false, "\(preset) turns on highlights its body cannot draw")
        }

        // Every card says something of its own.
        let presets = CollectionPreset.allCases
        #expect(Set(presets.map(\.displayName)).count == presets.count)
        #expect(Set(presets.map(\.subtitle)).count == presets.count)
        // Decision 167's three names.
        #expect(CollectionPreset.summaries.displayName == "Summaries")
        #expect(CollectionPreset.citationsWithSourceNotes.displayName == "Citations with source notes")
        #expect(CollectionPreset.fullTextWithEverything.displayName == "Full text with everything")
        #if canImport(UIKit)
        for preset in presets {
            #expect(UIImage(systemName: preset.systemImage) != nil, "\(preset)'s symbol \(preset.systemImage) does not exist")
        }
        #endif
    }

    /// The card in force is a comparison of the seven, so two templates whose seven agree would both be drawn in force
    /// on every collection either composes. Written over `allCases` (no case named) so that it compiles against any set
    /// of templates.
    @Test("No two templates write the same seven settings: the collection a template composes matches that template alone")
    @MainActor
    func presetsMatchOnlyThemselves() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        for preset in CollectionPreset.allCases {
            let coll = Collection(name: "Composed by \(preset.rawValue)")
            context.insert(coll)
            coll.applyDocuments(preset.documents)
            let active = CollectionPreset.allCases.filter { $0.matches(coll) }
            #expect(active == [preset], "\(preset)'s composition is matched by \(active.map(\.rawValue))")
        }
    }

    /// Decision 139: each of the five apparatus blocks comes with at least two templates besides the one that includes
    /// everything, so none is reached only with every option on. Over the suggested sets since L44, which carry the
    /// blocks decision 139's templates added, and written over `allCases`, the template that includes everything found
    /// as the one suggesting every block, so that it compiles against any set of templates (the four before L25 fail it:
    /// their Bibliography and Thematic Index came only with Scholarly edition).
    ///
    /// **Over decision 139's five blocks, named, and not the block types' `allCases`** (L58; the third review's J36):
    /// the Note on the Text is a block type, and every suggested set has it (the design's §4.3, L44), so it would pass
    /// this for nothing; L52 to L54's blocks are in no set (decision 173). `generatedBlockTypeVocabulary` pins every type
    /// that exists.
    @Test("Each apparatus block is suggested for at least two templates besides the one that includes everything")
    func everyApparatusBlockInTwoTemplates() {
        let everyBlock: Set<CollectionGeneratedBlockType> =
            [.bibliography, .chronology, .archivalSources, .personsIndex, .thematicIndex]
        let includesEverything = CollectionPreset.allCases.filter {
            $0.suggestedApparatus.blocks.isSuperset(of: everyBlock)
        }
        #expect(includesEverything.count == 1, "templates that suggest every block: \(includesEverything.map(\.rawValue))")
        let others = CollectionPreset.allCases.filter { !includesEverything.contains($0) }
        for block in everyBlock.sorted(by: { $0.rawValue < $1.rawValue }) {
            let carriers = others.filter { $0.suggestedApparatus.blocks.contains(block) }
            #expect(carriers.count >= 2, "\(block.rawValue) comes with \(carriers.map(\.rawValue)) besides everything")
        }
        // The design's §4.3: each suggested set also has the Note on the Text.
        #expect(CollectionPreset.allCases.allSatisfy { $0.suggestedApparatus.blocks.contains(.noteOnTheText) })
    }

    @Test("Composition summary sentence: leads with the body-depth phrasing and lists the enabled content")
    func compositionSummarySentence() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let coll = Collection(name: "Summary")
        context.insert(coll)

        // Full body, nothing else enabled → just the lead phrase, no "with" clause.
        coll.defaultBodyDepth = CollectionBodyDepth.full.rawValue
        coll.includeNotes = false
        coll.effectiveIncludeFootnotes = false
        coll.effectiveIncludeSourceNote = false
        coll.defaultIncludeHeadnote = false
        coll.applyHighlights = false
        coll.includeWordCloud = false
        #expect(coll.compositionSummarySentence == "Exports the full text of each document.")

        // Summary-only + headnotes + notes + footnotes → AI-summary lead + a "with" list.
        coll.defaultBodyDepth = CollectionBodyDepth.summaryOnly.rawValue
        coll.defaultIncludeHeadnote = true
        coll.includeNotes = true
        coll.effectiveIncludeFootnotes = true
        let s = coll.compositionSummarySentence
        #expect(s.contains("AI summary of each document"))
        #expect(s.contains("headnotes"))
        #expect(s.contains("your notes"))
        #expect(s.contains("footnotes"))
        #expect(s.hasSuffix("."))

        // Index/outline uses the citation-only-index lead.
        coll.defaultBodyDepth = CollectionBodyDepth.index.rawValue
        #expect(coll.compositionSummarySentence.contains("citation-only index"))
    }

    @Test("Headnote rendering: the italic abstract (or its placeholder) appears in HTML, DOCX, and PDF only when the entry requested one")
    func headnoteAcrossFormats() async throws {
        let withHeadnote = CollectionExportDocument(
            documentId: "d1", volumeId: "hnvol", sortOrder: 1,
            title: "Headnoted Memo", bodyText: "Headnoted body paragraph.",
            citation: "Headnoted Citation",
            includeHeadnote: true, headnoteText: "A concise scholarly abstract.")
        let placeholder = CollectionExportDocument(
            documentId: "d2", volumeId: "hnvol", sortOrder: 2,
            title: "Pending Memo", bodyText: "Pending body paragraph.",
            citation: "Pending Citation",
            includeHeadnote: true, headnoteText: nil)
        let plain = CollectionExportDocument(
            documentId: "d3", volumeId: "hnvol", sortOrder: 3,
            title: "Plain Memo", bodyText: "Plain body paragraph.",
            citation: "Plain Citation")
        let items: [CollectionExportItem] = [
            .document(withHeadnote), .document(placeholder), .document(plain)]
        let plainItems: [CollectionExportItem] = [.document(plain)]
        // Name must not contain "Headnote" — the absence assertions scan whole outputs.
        let metadata = CollectionExportMetadata(name: "Abstract Fixture", note: nil)

        // HTML — headnote block, the abstract, and the placeholder note; the headnote
        // stylesheet is emitted only on this page, never for a headnote-free one.
        let htmlURL = try await HTMLCollectionExporter().export(metadata: metadata, items: items)
        let html = try String(contentsOf: htmlURL, encoding: .utf8)
        #expect(html.contains("class=\"headnote\""))
        #expect(html.contains("<em>A concise scholarly abstract.</em>"))
        // L34 (J10): a requested headnote with nothing stored prints nothing in an export; only the
        // live preview shows its author the placeholder.
        #expect(!html.contains("class=\"headnote-missing\""))
        #expect(!html.contains("No stored summary for this document"))
        let htmlOffURL = try await HTMLCollectionExporter().export(metadata: metadata, items: plainItems)
        let htmlOff = try String(contentsOf: htmlOffURL, encoding: .utf8)
        #expect(!htmlOff.contains("headnote"))

        // DOCX — label + italic abstract + placeholder; absent without a request.
        let docx = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: metadata, items: items))
        func docxContains(_ s: String) -> Bool { docx.range(of: Data(s.utf8)) != nil }
        #expect(docxContains("Headnote"))
        #expect(docxContains("A concise scholarly abstract."))
        #expect(!docxContains("No stored summary for this document"))
        let docxOff = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: metadata, items: plainItems))
        #expect(docxOff.range(of: Data("Headnote".utf8)) == nil)

        // PDF — extract page text with PDFKit.
        let pdf = try Data(contentsOf: try await PDFCollectionExporter().export(
            metadata: metadata, items: items))
        let pdfDoc = try #require(PDFDocument(data: pdf))
        let pdfText = (0..<pdfDoc.pageCount)
            .compactMap { pdfDoc.page(at: $0)?.string }.joined(separator: "\n")
        #expect(pdfText.contains("Headnote"))
        #expect(pdfText.contains("A concise scholarly abstract."))
        #expect(!pdfText.contains("No stored summary for this document"))
        let pdfOff = try Data(contentsOf: try await PDFCollectionExporter().export(
            metadata: metadata, items: plainItems))
        let pdfOffDoc = try #require(PDFDocument(data: pdfOff))
        let pdfOffText = (0..<pdfOffDoc.pageCount)
            .compactMap { pdfOffDoc.page(at: $0)?.string }.joined(separator: "\n")
        #expect(!pdfOffText.contains("Headnote"))
    }

    @Test("AI attribution: exported generated summaries carry the Apple Intelligence caption in HTML, DOCX, and PDF; placeholders and summary-free collections carry none")
    func aiAttributionAcrossFormats() async throws {
        let label = CollectionAIAttribution.label()
        #expect(label.contains("AI-generated"))
        #expect(label.contains("Apple Intelligence"))
        // The future model-name seam takes precedence when a name is ever stored.
        #expect(CollectionAIAttribution.label(modelName: "TestModel 1").contains("TestModel 1"))

        let summaryDoc = CollectionExportDocument(
            documentId: "d1", volumeId: "aivol", sortOrder: 1,
            bodyDepth: .summaryOnly, title: "Summarized Memo",
            bodyText: "Full body never rendered.",
            citation: "Summarized Citation", summaryText: "A generated precis.")
        let headnoteDoc = CollectionExportDocument(
            documentId: "d2", volumeId: "aivol", sortOrder: 2,
            title: "Headnoted Memo", bodyText: "Headnoted body paragraph.",
            citation: "Headnoted Citation",
            includeHeadnote: true, headnoteText: "A generated abstract.")
        let placeholderDoc = CollectionExportDocument(
            documentId: "d3", volumeId: "aivol", sortOrder: 3,
            title: "Pending Memo", bodyText: "Pending body paragraph.",
            citation: "Pending Citation",
            includeHeadnote: true, headnoteText: nil)
        let plainDoc = CollectionExportDocument(
            documentId: "d4", volumeId: "aivol", sortOrder: 4,
            title: "Plain Memo", bodyText: "Plain body paragraph.",
            citation: "Plain Citation")
        let items: [CollectionExportItem] = [
            .document(summaryDoc), .document(headnoteDoc),
            .document(placeholderDoc), .document(plainDoc)]
        // A placeholder headnote renders no AI text, so it must NOT flip the
        // attribution layer on — only the plain and placeholder docs travel here.
        let offItems: [CollectionExportItem] = [.document(placeholderDoc), .document(plainDoc)]
        let metadata = CollectionExportMetadata(name: "Attribution Fixture", note: nil)

        // HTML — one caption per rendered summary (summary body + filled headnote),
        // none for the placeholder; the stylesheet is emitted only when a caption is.
        let htmlURL = try await HTMLCollectionExporter().export(metadata: metadata, items: items)
        let html = try String(contentsOf: htmlURL, encoding: .utf8)
        #expect(html.components(separatedBy: "class=\"ai-attribution\"").count - 1 == 2)
        #expect(html.contains(label))
        let htmlOffURL = try await HTMLCollectionExporter().export(metadata: metadata, items: offItems)
        let htmlOff = try String(contentsOf: htmlOffURL, encoding: .utf8)
        #expect(!htmlOff.contains("ai-attribution"))
        #expect(!htmlOff.contains("AI-generated"))

        // DOCX — the caption paragraph follows the summary and the filled headnote.
        let docx = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: metadata, items: items))
        #expect(docx.range(of: Data(label.utf8)) != nil)
        let docxOff = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: metadata, items: offItems))
        #expect(docxOff.range(of: Data("AI-generated".utf8)) == nil)

        // PDF — extract page text with PDFKit.
        let pdf = try Data(contentsOf: try await PDFCollectionExporter().export(
            metadata: metadata, items: items))
        let pdfDoc = try #require(PDFDocument(data: pdf))
        let pdfText = (0..<pdfDoc.pageCount)
            .compactMap { pdfDoc.page(at: $0)?.string }.joined(separator: "\n")
        #expect(pdfText.contains("AI-generated summary"))
        #expect(pdfText.contains("Apple Intelligence"))
        let pdfOff = try Data(contentsOf: try await PDFCollectionExporter().export(
            metadata: metadata, items: offItems))
        let pdfOffDoc2 = try #require(PDFDocument(data: pdfOff))
        let pdfOffText2 = (0..<pdfOffDoc2.pageCount)
            .compactMap { pdfOffDoc2.page(at: $0)?.string }.joined(separator: "\n")
        #expect(!pdfOffText2.contains("AI-generated"))
    }

    @Test("HTML footnote gate: options.includeFootnotes drives footnote emission for a rendered model — the legacy .all/.none behaviors, now independently combinable with the source note")
    func htmlFootnoteGate() {
        let model = FRUSDocumentRenderModel(
            documentId: "d1",
            bodyNodes: [.paragraph([.plainText("Gated body."),
                                    .footnoteMarker(id: "fn1", type: .editorial, sequentialNumber: 1, displayLabel: "1")])],
            footnotes: [.footnoteBody(id: "fn1", type: .editorial, printedNumber: "1",
                                      sequentialNumber: 1, displayLabel: "1",
                                      children: [.plainText("The footnote text.")])])
        let doc = CollectionExportDocument(
            documentId: "d1", volumeId: "fnvol", sortOrder: 1,
            title: "Footnoted", bodyText: "Gated body.",
            citation: "Footnoted Citation", renderModel: model,
            sourceNoteText: "RG 59, Central Files.")
        let items: [CollectionExportItem] = [.document(doc)]
        let metadata = CollectionExportMetadata(name: "Gate", note: nil)

        // includeFootnotes=true (legacy .all): footnote text renders; source note renders
        // too — the combination the tri-state could never express.
        var options = CollectionExportOptions()
        options.includeFootnotes = true
        options.includeSourceNote = true
        let on = CollectionItemHTMLRenderer(options: options).pageHTML(metadata: metadata, items: items)
        #expect(on.contains("The footnote text."))
        #expect(on.contains("RG 59, Central Files."))

        // includeFootnotes=false (legacy .none/.sourceNoteOnly): footnotes are stripped.
        options.includeFootnotes = false
        let off = CollectionItemHTMLRenderer(options: options).pageHTML(metadata: metadata, items: items)
        #expect(!off.contains("The footnote text."))
        #expect(off.contains("RG 59, Central Files."))   // source note is independent now
    }

    @Test("PDF/DOCX footnote gate (owner decision 2026-07-03): includeFootnotes now drives footnote emission in both formats — false drops the footnote bodies (markers stay, matching HTML); an untouched collection's derived (true,false) pair keeps footnotes, byte-identically for DOCX")
    func pdfDocxFootnoteGate() async throws {
        // Same fixture as htmlFootnoteGate: one paragraph with a marker + one footnote.
        let model = FRUSDocumentRenderModel(
            documentId: "d1",
            bodyNodes: [.paragraph([.plainText("Gated body."),
                                    .footnoteMarker(id: "fn1", type: .editorial, sequentialNumber: 1, displayLabel: "1")])],
            footnotes: [.footnoteBody(id: "fn1", type: .editorial, printedNumber: "1",
                                      sequentialNumber: 1, displayLabel: "1",
                                      children: [.plainText("The footnote text.")])])
        let doc = CollectionExportDocument(
            documentId: "d1", volumeId: "fnvol", sortOrder: 1,
            title: "Footnoted", bodyText: "Gated body.",
            citation: "Footnoted Citation", renderModel: model,
            sourceNoteText: "RG 59, Central Files.")
        let items: [CollectionExportItem] = [.document(doc)]
        let metadata = CollectionExportMetadata(name: "Gate", note: nil)

        var onOptions = CollectionExportOptions()
        onOptions.includeFootnotes = true
        onOptions.includeSourceNote = true
        var offOptions = onOptions
        offOptions.includeFootnotes = false

        // DOCX — the stored-mode ZIP keeps document.xml/footnotes.xml uncompressed, so
        // XML substrings are directly searchable in the package bytes.
        let docxOn = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: metadata, items: items, options: onOptions))
        func onContains(_ s: String) -> Bool { docxOn.range(of: Data(s.utf8)) != nil }
        #expect(onContains("The footnote text."))
        #expect(onContains("<w:footnoteReference w:customMarkFollows=\"1\" w:id="))
        #expect(onContains("RG 59, Central Files."))
        let docxOff = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: metadata, items: items, options: offOptions))
        func offContains(_ s: String) -> Bool { docxOff.range(of: Data(s.utf8)) != nil }
        #expect(!offContains("The footnote text."))
        #expect(!offContains("<w:footnoteReference "))
        #expect(offContains("Gated body."))
        // Markers survive as plain superscript label runs — HTML likewise keeps its
        // .fn-marker buttons when footnote bodies are dropped.
        #expect(offContains("<w:vertAlign w:val=\"superscript\"/>"))
        #expect(offContains("RG 59, Central Files."))   // source note is independent

        // PDF — extract page text with PDFKit.
        let pdfOn = try Data(contentsOf: try await PDFCollectionExporter().export(
            metadata: metadata, items: items, options: onOptions))
        let pdfOnDoc = try #require(PDFDocument(data: pdfOn))
        let pdfOnText = (0..<pdfOnDoc.pageCount)
            .compactMap { pdfOnDoc.page(at: $0)?.string }.joined(separator: "\n")
        #expect(pdfOnText.contains("The footnote text."))
        #expect(pdfOnText.contains("RG 59, Central Files."))
        let pdfOff = try Data(contentsOf: try await PDFCollectionExporter().export(
            metadata: metadata, items: items, options: offOptions))
        let pdfOffDoc = try #require(PDFDocument(data: pdfOff))
        let pdfOffText = (0..<pdfOffDoc.pageCount)
            .compactMap { pdfOffDoc.page(at: $0)?.string }.joined(separator: "\n")
        #expect(!pdfOffText.contains("The footnote text."))
        #expect(pdfOffText.contains("Gated body."))
        #expect(pdfOffText.contains("RG 59, Central Files."))

        // Untouched-collection identity: a legacy footnoteStyle "all" collection with a
        // nil pair derives (true, false) — building options from it produces DOCX bytes
        // identical to the default-options path (the ZIP writer zeroes timestamps and
        // the cover date is day-granular), and the footnote text still renders. This is
        // exactly today's ungated output for an untouched collection; only legacy
        // none/sourceNoteOnly collections change, BY DESIGN (owner decision 2026-07-03).
        let untouched = Collection(name: "Untouched")
        #expect(untouched.includeFootnotes == nil)
        var derived = CollectionExportOptions()
        derived.includeFootnotes = untouched.effectiveIncludeFootnotes
        derived.includeSourceNote = untouched.effectiveIncludeSourceNote
        let derivedDocx = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: metadata, items: items, options: derived))
        let defaultDocx = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: metadata, items: items))
        #expect(derivedDocx == defaultDocx)
        #expect(derivedDocx.range(of: Data("The footnote text.".utf8)) != nil)
        // (No source-note assertion here: that gate lives in the resolver — it only
        // populates `sourceNoteText` when includeSourceNote is on — and this fixture
        // sets the field directly, bypassing the resolver.)
        // PDF, same derivation: footnotes render for the untouched default.
        let derivedPDF = try Data(contentsOf: try await PDFCollectionExporter().export(
            metadata: metadata, items: items, options: derived))
        let derivedPDFDoc = try #require(PDFDocument(data: derivedPDF))
        let derivedPDFText = (0..<derivedPDFDoc.pageCount)
            .compactMap { derivedPDFDoc.page(at: $0)?.string }.joined(separator: "\n")
        #expect(derivedPDFText.contains("The footnote text."))
    }

    @Test("NativeFormat v2 Phase 5 keys: footnote pair and headnote fields round-trip; absent keys leave the model defaults (nil pair, no headnote)")
    func nativePhase5RoundTrip() throws {
        let container = try ModelContainer.makeTestContainer()
        let sourceCtx = ModelContext(container)

        let coll = Collection(name: "P5")
        coll.effectiveIncludeFootnotes = true
        coll.effectiveIncludeSourceNote = true
        sourceCtx.insert(coll)
        let pickedSummaryId = UUID()
        let d = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "v1", sortOrder: 0)
        d.includeHeadnote = true
        d.headnoteSummaryId = pickedSummaryId
        d.collection = coll
        sourceCtx.insert(d)
        try sourceCtx.save()

        let file = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        // Phase 5 features ride v2 under the tolerant reader — no new bump, floor stays 1.
        #expect(file.formatVersion == 2)
        #expect(file.minimumReaderVersion == 1)
        #expect(file.composition.includeFootnotes == true)
        #expect(file.composition.includeSourceNote == true)
        #expect(file.composition.footnoteStyle == "all")   // legacy raw still written
        #expect(file.entries.first?.includeHeadnote == true)
        // L58 (decision 166): a headnote travels as its text, never as an id of the sender's library. The pick names
        // no summary this store holds, so no text travels either, and the recipient's own summary may fill it.
        #expect(file.entries.first?.headnoteSummaryId == nil)
        #expect(file.entries.first?.headnote == nil)

        // encode → decode → apply reconstructs everything.
        let data = try NativeCollectionSerializer.encode(file)
        let destContainer = try ModelContainer.makeTestContainer()
        let destCtx = ModelContext(destContainer)
        let imported = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(data), into: destCtx)
        try destCtx.save()
        #expect(imported.includeFootnotes == true)
        #expect(imported.includeSourceNote == true)
        #expect(imported.footnoteStyle == "all")
        let importedEntry = try #require((imported.documentEntries ?? []).first)
        #expect(importedEntry.includeHeadnote == true)
        #expect(importedEntry.headnoteSummaryId == nil, "no id travels (L58)")

        // A v1 file (no Phase 5 keys) leaves the defaults: nil pair, headnote at Default (nil).
        // Composer redesign widened includeHeadnote to optional, so an absent key now imports as
        // nil (Default → inherits the collection default, false here) rather than an explicit false —
        // the same "no headnote" behavior, a different sentinel.
        let v1JSON = Data(#"{"format":"fruscollection","formatVersion":1,"name":"Old","composition":{"defaultBodyDepth":"full","footnoteStyle":"sourceNoteOnly","tocStyle":"citation","applyHighlights":false,"includeNotes":true,"includeWordCloud":false},"entries":[{"kind":"document","documentId":"d1","volumeId":"v1"}]}"#.utf8)
        let old = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(v1JSON), into: destCtx)
        #expect(old.includeFootnotes == nil)
        #expect(old.includeSourceNote == nil)
        #expect(old.effectiveIncludeSourceNote == true)   // derived from the legacy style
        let oldEntry = try #require((old.documentEntries ?? []).first)
        #expect(oldEntry.includeHeadnote == nil)
        #expect(oldEntry.headnoteSummaryId == nil)
    }

    @Test("NativeFormat write-minimum: any Phase 5 feature — a pair member or a headnote — flips the file to v2; clearing them restores v1")
    func nativePhase5WriteMinimumFlips() throws {
        let container = try ModelContainer.makeTestContainer()
        let ctx = ModelContext(container)
        let coll = Collection(name: "Flip")
        ctx.insert(coll)
        let d = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "v1", sortOrder: 0)
        d.collection = coll
        ctx.insert(d)
        try ctx.save()

        func makeFile() -> FRUSCollectionFile {
            NativeCollectionSerializer.makeFile(
                from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        }
        #expect(makeFile().formatVersion == 1)             // untouched: write-minimum v1

        coll.includeFootnotes = true                       // one pair member set → v2
        #expect(makeFile().formatVersion == 2)
        coll.includeFootnotes = nil
        #expect(makeFile().formatVersion == 1)

        d.includeHeadnote = true                           // a headnote request → v2
        #expect(makeFile().formatVersion == 2)
        d.includeHeadnote = false                          // L58 (decision 193; J6): Off is written as Off → v2
        #expect(makeFile().formatVersion == 2)
        #expect(makeFile().entries.first?.includeHeadnote == false)
        d.includeHeadnote = nil                            // Default omits the key → v1
        #expect(makeFile().formatVersion == 1)

        d.headnoteSummaryId = UUID()                       // L58: a pick alone writes no id (decision 166), and with
        #expect(makeFile().formatVersion == 1)             // the headnote off nothing travels → still v1
        d.headnoteSummaryId = nil
        #expect(makeFile().formatVersion == 1)

        coll.defaultIncludeHeadnote = true                 // the collection headnote default → v2
        #expect(makeFile().formatVersion == 2)
        #expect(makeFile().composition.defaultIncludeHeadnote == true)
        coll.defaultIncludeHeadnote = false                // cleared → omitted → v1
        #expect(makeFile().formatVersion == 1)
        #expect(makeFile().composition.defaultIncludeHeadnote == nil)

        d.applyHighlightsOverride = true                   // any override → v2
        #expect(makeFile().formatVersion == 2)
        d.applyHighlightsOverride = nil
        #expect(makeFile().formatVersion == 1)

        d.includeRelatedDocuments = true                   // the A10 opt-in → v2
        #expect(makeFile().formatVersion == 2)
        d.includeRelatedDocuments = nil
        #expect(makeFile().formatVersion == 1)

        // selectedHighlightIds alone must NOT flip the file: it never serializes
        // (device-local highlight UUIDs — the highlights don't travel with the file).
        d.selectedHighlightIds = [UUID()]
        #expect(makeFile().formatVersion == 1)
        d.selectedHighlightIds = []
    }

    // MARK: - Override cascade + related documents (Authoring Phase 5)

    @Test("Outline generic cascade: a deeper heading's value shadows a shallower ancestor's; a valueless sibling resets to the ancestor; typed values, one walk per field")
    func outlineGenericOverrideCascade() {
        func heading(_ level: Int) -> CollectionOutline.StructuralRef {
            .init(isHeading: true, level: level, bodyDepthOverride: nil)
        }
        let doc = CollectionOutline.StructuralRef(isHeading: false, level: 1,
                                                  bodyDepthOverride: nil)
        // H1(l1,true) H2(l2,false) doc H3(l2,nil) doc H4(l1,nil) doc
        let refs = [heading(1), heading(2), doc, heading(2), doc, heading(1), doc]
        let values: [Bool?] = [true, false, nil, nil, nil, nil, nil]
        let resolved = CollectionOutline.sectionOverrideValues(refs, headingValues: values)
        #expect(resolved == [true, false, false, true, true, nil, nil])

        // The body-depth cascade is the same core (delegation check).
        let depthRefs = [
            CollectionOutline.StructuralRef(isHeading: true, level: 1, bodyDepthOverride: "index"),
            doc,
            CollectionOutline.StructuralRef(isHeading: true, level: 1, bodyDepthOverride: nil),
            doc,
        ]
        #expect(CollectionOutline.sectionBodyDepthOverrides(depthRefs) ==
                ["index", "index", nil, nil])
    }

    @Test("Override cascade: entry beats section beats collection, per field — resolved through the one resolver pipeline")
    @MainActor
    func overrideCascadeResolution() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let promptB = UUID()
        let promptC = UUID()
        let coll = Collection(name: "Cascade")
        coll.defaultBodyDepth = "full"
        coll.applyHighlights = false          // collection default: highlights off
        context.insert(coll)

        // One highlight each on d1 and d2, so the highlight gate is observable.
        for did in ["d1", "d2"] {
            context.insert(DocumentHighlight(
                volumeId: "cascvol", documentId: did,
                startOffset: 0, endOffset: 4,
                colorTag: "yellow", selectedText: "text",
                renderingVersion: "cascade000000000"))
        }

        // d0 precedes every heading: pure collection defaults.
        let d0 = CollectionEntry(collectionId: coll.id, documentId: "d0",
                                 volumeId: "cascvol", sortOrder: 0)
        // The heading sets section defaults for everything below it.
        let h = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "",
                                sortOrder: 1)
        h.entryKind = .heading
        h.text = "Part I"
        h.applyHighlightsOverride = true
        h.includeNotesOverride = false
        h.includeFootnotesOverride = false
        h.summaryPromptIdOverride = promptB
        // d1 has no overrides of its own: the section's apply.
        let d1 = CollectionEntry(collectionId: coll.id, documentId: "d1",
                                 volumeId: "cascvol", sortOrder: 2)
        // d2 sets its own: the entry beats the section.
        let d2 = CollectionEntry(collectionId: coll.id, documentId: "d2",
                                 volumeId: "cascvol", sortOrder: 3)
        d2.applyHighlightsOverride = false
        d2.includeFootnotesOverride = true
        d2.summaryPromptIdOverride = promptC
        for entry in [d0, h, d1, d2] { context.insert(entry) }
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let items = try await resolver.resolve(collection: coll, entries: [d0, h, d1, d2],
                                               allNotes: [], purpose: .preview)
        let docs = items.documents
        try #require(docs.count == 3)

        // d0: nothing resolved anywhere — payload overrides nil, collection gates apply.
        #expect(docs[0].applyHighlightsOverride == nil)
        #expect(docs[0].includeNotesOverride == nil)
        #expect(docs[0].includeFootnotesOverride == nil)
        #expect(docs[0].summaryPromptIdOverride == nil)
        #expect(docs[0].highlights.isEmpty)               // collection applyHighlights false

        // d1: the section defaults apply — including the highlight fetch itself.
        #expect(docs[1].applyHighlightsOverride == true)
        #expect(docs[1].includeNotesOverride == false)
        #expect(docs[1].includeFootnotesOverride == false)
        #expect(docs[1].summaryPromptIdOverride == promptB)
        #expect(docs[1].highlights.count == 1)            // section turned highlights on

        // d2: its own overrides beat the section's.
        #expect(docs[2].applyHighlightsOverride == false)
        #expect(docs[2].includeFootnotesOverride == true)
        #expect(docs[2].summaryPromptIdOverride == promptC)
        #expect(docs[2].highlights.isEmpty)               // entry turned highlights back off
        #expect(docs[2].includeNotesOverride == false)    // un-overridden field: section's
    }

    @Test("Per-highlight selection (A8): selectedHighlightIds filter the injected set; empty means all; stale ids just filter")
    @MainActor
    func selectedHighlightFiltering() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let coll = Collection(name: "Selection")
        coll.defaultBodyDepth = "full"
        coll.applyHighlights = true
        context.insert(coll)

        var highlights: [DocumentHighlight] = []
        for (i, offset) in [0, 10, 20].enumerated() {
            let hl = DocumentHighlight(
                volumeId: "selvol", documentId: "d1",
                startOffset: offset, endOffset: offset + 4,
                colorTag: i == 1 ? "green" : "yellow",
                selectedText: "pass", renderingVersion: "selection0000000")
            context.insert(hl)
            highlights.append(hl)
        }
        let entry = CollectionEntry(collectionId: coll.id, documentId: "d1",
                                    volumeId: "selvol", sortOrder: 0)
        context.insert(entry)
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)

        // Empty selection = all highlights (the pre-override behavior).
        let all = try await resolver.resolve(collection: coll, entries: [entry],
                                             allNotes: [], purpose: .preview)
        #expect(try #require(docPayload(all[0])).highlights.count == 3)

        // A subset selection filters to exactly those highlights.
        entry.selectedHighlightIds = [highlights[0].id, highlights[2].id]
        let subset = try await resolver.resolve(collection: coll, entries: [entry],
                                                allNotes: [], purpose: .preview)
        let picked = try #require(docPayload(subset[0])).highlights
        #expect(picked.count == 2)
        #expect(Set(picked.map(\.startOffset)) == [0, 20])

        // Stale ids (deleted/unsynced highlights) simply filter — never crash, never all.
        entry.selectedHighlightIds = [UUID()]
        let stale = try await resolver.resolve(collection: coll, entries: [entry],
                                               allNotes: [], purpose: .preview)
        #expect(try #require(docPayload(stale[0])).highlights.isEmpty)
    }

    @Test("Related documents (A10): only in-collection targets survive, in collection order, deduplicated, self excluded")
    func relatedDocumentsInCollectionOnly() {
        let membership: [(volumeId: String, documentId: String)] = [
            ("v1", "d1"), ("v1", "d2"), ("v2", "d5"), ("v1", "d9"),
        ]
        // Outbound edges from v1/d1: an in-collection target twice (dedupe), a target
        // outside the collection (dropped), itself (excluded), and a later member.
        let targets: [(volumeId: String, documentId: String)] = [
            ("v1", "d9"), ("v3", "d7"), ("v1", "d1"), ("v1", "d2"), ("v1", "d2"),
        ]
        let related = CollectionContentResolver.relatedDocumentTargets(
            outboundTargets: targets,
            selfVolumeId: "v1", selfDocumentId: "d1",
            collectionDocuments: membership)
        #expect(related.map { "\($0.volumeId)/\($0.documentId)" } == ["v1/d2", "v1/d9"])

        // No outbound edges → empty; a document not in the membership referencing
        // members still yields collection-ordered results.
        #expect(CollectionContentResolver.relatedDocumentTargets(
            outboundTargets: [], selfVolumeId: "v1", selfDocumentId: "d1",
            collectionDocuments: membership).isEmpty)
    }

    @Test("Summary prompt override: the effective prompt picks the stored summary per entry; un-overridden entries keep the collection prompt")
    @MainActor
    func summaryPromptOverridePick() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let promptA = UUID()
        let promptB = UUID()
        let coll = Collection(name: "Prompts")
        coll.defaultBodyDepth = "summaryOnly"
        coll.summaryPromptId = promptA
        context.insert(coll)

        context.insert(GeneratedSummary(documentId: "d1", volumeId: "provol",
                                        promptId: promptA, responseText: "Prompt A summary."))
        context.insert(GeneratedSummary(documentId: "d2", volumeId: "provol",
                                        promptId: promptA, responseText: "Prompt A other."))
        context.insert(GeneratedSummary(documentId: "d2", volumeId: "provol",
                                        promptId: promptB, responseText: "Prompt B summary."))

        let e1 = CollectionEntry(collectionId: coll.id, documentId: "d1",
                                 volumeId: "provol", sortOrder: 0)
        let e2 = CollectionEntry(collectionId: coll.id, documentId: "d2",
                                 volumeId: "provol", sortOrder: 1)
        e2.summaryPromptIdOverride = promptB
        context.insert(e1)
        context.insert(e2)
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let items = try await resolver.resolve(collection: coll, entries: [e1, e2],
                                               allNotes: [], purpose: .preview)
        let docs = items.documents
        try #require(docs.count == 2)
        #expect(docs[0].summaryText == "Prompt A summary.")   // collection prompt
        #expect(docs[1].summaryText == "Prompt B summary.")   // entry override wins
        #expect(docs[1].summaryPromptIdOverride == promptB)
    }

    @Test("NativeFormat overrides: the six override keys round-trip on documents and headings; selectedHighlightIds never serializes and imports empty")
    func nativeOverrideRoundTrip() throws {
        let container = try ModelContainer.makeTestContainer()
        let ctx = ModelContext(container)

        let promptId = UUID()
        let highlightId = UUID()
        let coll = Collection(name: "Overrides")
        ctx.insert(coll)
        let h = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "",
                                sortOrder: 0)
        h.entryKind = .heading
        h.text = "Part I"
        h.includeNotesOverride = false
        h.includeRelatedDocuments = true
        h.collection = coll
        let d = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "v1",
                                sortOrder: 1)
        d.applyHighlightsOverride = true
        d.includeSourceNoteOverride = true
        d.includeFootnotesOverride = false
        d.summaryPromptIdOverride = promptId
        d.selectedHighlightIds = [highlightId]     // device-local: must NOT travel
        d.collection = coll
        ctx.insert(h); ctx.insert(d)
        try ctx.save()

        let file = NativeCollectionSerializer.makeFile(
            from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        #expect(file.formatVersion == 2)            // overrides are a v2 feature
        #expect(file.minimumReaderVersion == 1)     // …but degradable: floor stays 1

        let data = try NativeCollectionSerializer.encode(file)
        let json = String(decoding: data, as: UTF8.self)
        for key in ["applyHighlightsOverride", "includeNotesOverride",
                    "includeSourceNoteOverride", "includeFootnotesOverride",
                    "summaryPromptIdOverride", "includeRelatedDocuments"] {
            #expect(json.contains("\"\(key)\""), "override key '\(key)' should serialize")
        }
        // The highlight-UUID-leak guard: no key, no value.
        #expect(!json.contains("selectedHighlightIds"))
        #expect(!json.contains(highlightId.uuidString))

        // Import onto a fresh store: overrides reconstruct; the highlight selection
        // resets to empty = all-of-the-recipient's-highlights semantics.
        let container2 = try ModelContainer.makeTestContainer()
        let ctx2 = ModelContext(container2)
        let imported = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(data), into: ctx2)
        try ctx2.save()
        let entries = (imported.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        try #require(entries.count == 2)
        #expect(entries[0].entryKind == .heading)
        #expect(entries[0].includeNotesOverride == false)
        #expect(entries[0].includeRelatedDocuments == true)
        #expect(entries[0].applyHighlightsOverride == nil)
        #expect(entries[1].applyHighlightsOverride == true)
        #expect(entries[1].includeSourceNoteOverride == true)
        #expect(entries[1].includeFootnotesOverride == false)
        #expect(entries[1].summaryPromptIdOverride == promptId)
        #expect(entries[1].selectedHighlightIds.isEmpty)

        // Export → import → export is byte-identical (round-trip invariant).
        let file2 = NativeCollectionSerializer.makeFile(
            from: imported, includeNotes: false, resolveNoteTexts: { _ in [] })
        #expect(try NativeCollectionSerializer.encode(file2) == data)
    }

    // MARK: - Excerpt entries (Authoring Phase 5)

    @Test("Excerpt factory: highlight → capture → entry copies passage, provenance, anchors, and colour; textless highlights yield no capture")
    @MainActor
    func excerptFactoryFieldCopy() throws {
        let highlight = DocumentHighlight(
            volumeId: "frus1969-76v01", documentId: "d42",
            startOffset: 120, endOffset: 168,
            colorTag: "blue",
            selectedText: "The frozen verbatim passage.",
            renderingVersion: "abcdef0123456789")

        let capture = try #require(CollectionExcerpts.capture(from: highlight))
        #expect(capture.text == "The frozen verbatim passage.")
        #expect(capture.volumeId == "frus1969-76v01")
        #expect(capture.documentId == "d42")
        #expect(capture.start == 120)
        #expect(capture.end == 168)
        #expect(capture.renderingVersion == "abcdef0123456789")
        #expect(capture.colorTag == "blue")

        let collectionId = UUID()
        let entry = CollectionExcerpts.makeEntry(from: capture, collectionId: collectionId,
                                                 sortOrder: 3)
        #expect(entry.entryKind == .excerpt)
        #expect(entry.kind == "excerpt")
        #expect(entry.text == "The frozen verbatim passage.")
        #expect(entry.documentId == "d42")
        #expect(entry.volumeId == "frus1969-76v01")
        #expect(entry.sortOrder == 3)
        #expect(entry.excerptStart == 120)
        #expect(entry.excerptEnd == 168)
        #expect(entry.excerptRenderingVersion == "abcdef0123456789")
        #expect(entry.excerptColorTag == "blue")

        // A pre-Session-131 highlight (no stored text) has no passage to freeze.
        let textless = DocumentHighlight(
            volumeId: "v", documentId: "d1", startOffset: 0, endOffset: 5,
            selectedText: "", renderingVersion: "ffff000011112222")
        #expect(CollectionExcerpts.capture(from: textless) == nil)

        // A text-only selection capture (footnote selection: no offsets, no version)
        // still freezes into a valid entry with nil anchors.
        let selectionOnly = CollectionExcerptCapture(
            text: "Footnote passage.", volumeId: "v", documentId: "d2",
            start: nil, end: nil, renderingVersion: nil, colorTag: nil)
        let plainEntry = CollectionExcerpts.makeEntry(from: selectionOnly,
                                                      collectionId: collectionId, sortOrder: 0)
        #expect(plainEntry.entryKind == .excerpt)
        #expect(plainEntry.excerptStart == nil)
        #expect(plainEntry.excerptEnd == nil)
        #expect(plainEntry.excerptRenderingVersion == nil)
        #expect(plainEntry.excerptColorTag == nil)
    }

    @Test("Excerpt capture contract: a flat-text span crossing block boundaries restores paragraph breaks, excludes offset-invisible content, and renders one <p> per paragraph")
    func blockAwareExcerptCapture() {
        // Two paragraphs plus a footnote marker: the flat text fuses the paragraphs
        // with no separator ("…the proposal.The Secretary…") and the marker digit is
        // offset-invisible (data-skip) — the two defects a raw slice / raw
        // sel.toString() capture exhibits.
        let model = FRUSDocumentRenderModel(
            documentId: "d1",
            bodyNodes: [
                .paragraph([.plainText("They agreed to the proposal."),
                            .footnoteMarker(id: "fn1", type: .editorial, sequentialNumber: 1, displayLabel: "1")]),
                .paragraph([.plainText("The Secretary replied at once.")]),
            ],
            footnotes: [])

        // The block partition is exactly the flat text, re-cut at block seams — so
        // flat-text offsets index into the joined blocks unchanged.
        let flat = buildFlatText(from: model)
        #expect(flat == "They agreed to the proposal.The Secretary replied at once.")
        #expect(buildFlatTextBlocks(from: model).joined() == flat)

        // A cross-paragraph span keeps its paragraph break; the marker digit the
        // offsets exclude never appears in the frozen passage.
        let spanning = flatTextExcerpt(from: model, start: 15, end: flat.utf16.count)
        #expect(spanning == "the proposal.\n\nThe Secretary replied at once.")

        // A single-block span is exactly the raw flat-text slice (pre-fix behavior).
        #expect(flatTextExcerpt(from: model, start: 0, end: 4) == "They")

        // Empty/inverted spans return nil — callers fall back to their old behavior.
        #expect(flatTextExcerpt(from: model, start: 5, end: 5) == nil)
        #expect(flatTextExcerpt(from: model, start: -1, end: 4) == nil)

        // The frozen two-paragraph passage renders two <p> elements inside the
        // excerpt blockquote (the HTML renderer serves export, preview, and PDF;
        // DOCX splits on the same "\n\n").
        let excerpt = CollectionExportExcerpt(
            text: spanning ?? "", documentId: "d1", volumeId: "v1",
            citation: "", colorTag: nil)
        let html = CollectionItemHTMLRenderer(options: CollectionExportOptions())
            .itemHTML(.excerpt(excerpt))
        #expect(html.contains("<p>the proposal.</p>"))
        #expect(html.contains("<p>The Secretary replied at once.</p>"))
    }

    @Test("Resolver excerpt pass-through: frozen text + citation fallback + colour; empty-text excerpts are skipped; the source volume is never required")
    @MainActor
    func resolverExcerptPassThrough() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()   // no downloadManager/pipeline — nothing to parse

        let coll = Collection(name: "Excerpted")
        context.insert(coll)

        let h = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        h.entryKind = .heading
        h.text = "Part I"

        let ex = CollectionEntry(collectionId: coll.id, documentId: "d7",
                                 volumeId: "excerptvol", sortOrder: 1)
        ex.entryKind = .excerpt
        ex.text = "Quoted passage.\n\nSecond paragraph."
        ex.excerptStart = 10
        ex.excerptEnd = 55
        ex.excerptRenderingVersion = "0011223344556677"
        ex.excerptColorTag = "pink"

        let empty = CollectionEntry(collectionId: coll.id, documentId: "d8",
                                    volumeId: "excerptvol", sortOrder: 2)
        empty.entryKind = .excerpt
        empty.text = ""    // malformed: nothing to quote — skipped defensively

        for entry in [h, ex, empty] { context.insert(entry) }
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let items = try await resolver.resolve(
            collection: coll, entries: [ex, empty, h], allNotes: [], purpose: .preview)

        #expect(items.map(kindLabel) == ["heading", "excerpt"])
        guard case .excerpt(let payload) = items[1] else {
            Issue.record("items[1] should be an excerpt")
            return
        }
        #expect(payload.text == "Quoted passage.\n\nSecond paragraph.")   // verbatim
        #expect(payload.documentId == "d7")
        #expect(payload.volumeId == "excerptvol")
        #expect(payload.citation == "excerptvol/d7")   // manifest-less fallback, like documents
        #expect(payload.colorTag == "pink")
        #expect(payload.color == .pink)
    }

    @Test("NativeFormat excerpts: any excerpt forces v2 (a v1 reader can never see one); content + anchors round-trip; the source highlight's UUID never serializes")
    @MainActor
    func nativeExcerptRoundTrip() throws {
        let container = try ModelContainer.makeTestContainer()
        let sourceCtx = ModelContext(container)

        let coll = Collection(name: "Quotations")
        sourceCtx.insert(coll)
        let highlight = DocumentHighlight(
            volumeId: "frus1969-76v01", documentId: "d42",
            startOffset: 5, endOffset: 30, colorTag: "yellow",
            selectedText: "A quoted line of despatch text.",
            renderingVersion: "1234abcd5678ef90")
        sourceCtx.insert(highlight)
        let capture = try #require(CollectionExcerpts.capture(from: highlight))
        let entry = CollectionExcerpts.makeEntry(from: capture, collectionId: coll.id,
                                                 sortOrder: 0)
        entry.collection = coll
        sourceCtx.insert(entry)
        try sourceCtx.save()

        func makeFile() -> FRUSCollectionFile {
            NativeCollectionSerializer.makeFile(
                from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        }

        // Write-minimum can't apply once an excerpt exists: the file is v2, so an
        // old-style (v1-only) reader never sees the excerpt kind at all.
        let file = makeFile()
        #expect(file.formatVersion == 2)
        #expect(file.minimumReaderVersion == 1)
        let fileEntry = try #require(file.entries.first)
        #expect(fileEntry.kind == "excerpt")
        #expect(fileEntry.text == "A quoted line of despatch text.")
        #expect(fileEntry.documentId == "d42")
        #expect(fileEntry.volumeId == "frus1969-76v01")
        #expect(fileEntry.excerptStart == 5)
        #expect(fileEntry.excerptEnd == 30)
        #expect(fileEntry.excerptRenderingVersion == "1234abcd5678ef90")
        #expect(fileEntry.excerptColorTag == "yellow")

        // Content + colour + provenance + anchors — NEVER the highlight's UUID.
        let json = String(decoding: try NativeCollectionSerializer.encode(file), as: UTF8.self)
        #expect(!json.contains(highlight.id.uuidString))

        // Round-trip onto a fresh store reconstructs the excerpt entry.
        let destContainer = try ModelContainer.makeTestContainer()
        let destCtx = ModelContext(destContainer)
        let imported = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(Data(json.utf8)), into: destCtx)
        try destCtx.save()
        let importedEntry = try #require((imported.documentEntries ?? []).first)
        #expect(importedEntry.entryKind == .excerpt)
        #expect(importedEntry.text == "A quoted line of despatch text.")
        #expect(importedEntry.documentId == "d42")
        #expect(importedEntry.volumeId == "frus1969-76v01")
        #expect(importedEntry.excerptStart == 5)
        #expect(importedEntry.excerptEnd == 30)
        #expect(importedEntry.excerptRenderingVersion == "1234abcd5678ef90")
        #expect(importedEntry.excerptColorTag == "yellow")

        // Deleting the excerpt restores the v1 write-minimum (nothing else v2 here).
        sourceCtx.delete(entry)
        try sourceCtx.save()
        #expect(makeFile().formatVersion == 1)

        // Tolerant reader: a hypothetical FUTURE kind in a v2 file still skips —
        // excerpts didn't weaken the unknown-kind guard.
        let futureJSON = Data(#"{"format":"fruscollection","formatVersion":2,"minimumReaderVersion":1,"name":"F","composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation","applyHighlights":false,"includeNotes":true,"includeWordCloud":false},"entries":[{"kind":"hologram","text":"x"},{"kind":"excerpt","documentId":"d1","volumeId":"v1","text":"Kept."}]}"#.utf8)
        let futureImport = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(futureJSON), into: destCtx)
        let futureEntries = (futureImport.documentEntries ?? [])
        try #require(futureEntries.count == 1)          // hologram skipped, excerpt kept
        #expect(futureEntries[0].entryKind == .excerpt)
        #expect(futureEntries[0].text == "Kept.")
    }

    @Test("Move engine: excerpt entries move as single rows (like prose) and travel inside their section's block")
    func excerptMovesLikeProse() {
        // Model-backed: [H A, excerpt, doc, H B, doc] — dragging H A to the end takes
        // its excerpt and document along as one block.
        let hA = outlineEntry(kind: .heading, level: 1, order: 0, text: "A")
        let ex = outlineEntry(kind: .excerpt, order: 1, text: "Quoted.")
        let d1 = outlineEntry(kind: .document, order: 2)
        let hB = outlineEntry(kind: .heading, level: 1, order: 3, text: "B")
        let d2 = outlineEntry(kind: .document, order: 4)
        let entries = [hA, ex, d1, hB, d2]

        let sectionMove = CollectionOutline.applyingMove(entries, fromIndex: 0, toOffset: 5)
        #expect(sectionMove?.map(\.text) == [Optional("B"), nil, Optional("A"), Optional("Quoted."), nil])

        // The excerpt itself moves as a single row (non-heading), with onMove semantics:
        // dropped at the very end, past H B's document.
        let rowMove = CollectionOutline.applyingMove(entries, fromIndex: 1, toOffset: 5)
        #expect(rowMove?.map(\.text) == [Optional("A"), nil, Optional("B"), nil, Optional("Quoted.")])
        // Self-drop is a no-op, exactly like prose/document rows.
        #expect(CollectionOutline.applyingMove(entries, fromIndex: 1, toOffset: 2) == nil)

        // The editors' post-move tail applies unchanged: reindex leaves 0..n.
        for (i, e) in (rowMove ?? []).enumerated() { e.sortOrder = i }
        #expect(rowMove?.map(\.sortOrder) == [0, 1, 2, 3, 4])
    }

    // MARK: - Generated apparatus blocks (Authoring Phase 6)

    @Test("Generated block vocabulary: raw values are the frozen serialization strings; position hints and kind membership hold")
    func generatedBlockTypeVocabulary() {
        // The raw values are persisted (entry field + .fruscollection key) — renaming
        // any of them is a data-format break, so they are pinned here. L58 adds the Note on the Text, whose string
        // 1.0 keeps as an inert block (the file run of 2026-11-27), and L51 Documents Cited, Not Included before it, so
        // that step 2 lists it with the other lists and the Note last; a build before L51 keeps it inert too. L52 adds
        // Abbreviations & Terms after it, before the Note, for the same reason; a build before L52 keeps it inert. L53 adds
        // Archival Files Cited after that, before the Note; a build before L53 keeps it inert.
        #expect(CollectionGeneratedBlockType.allCases.map(\.rawValue) ==
                ["bibliography", "chronology", "archivalSources", "personsIndex", "thematicIndex", "documentsCited",
                 "abbreviations", "archivalFilesCited", "noteOnTheText"])
        // Chronology opens the reader (front matter); everything else is back matter, the Note added last.
        #expect(CollectionGeneratedBlockType.chronology.defaultPosition == .frontMatter)
        for type in CollectionGeneratedBlockType.allCases where type != .chronology {
            #expect(type.defaultPosition == .backMatter)
        }
        // Every block but the Note is a list of the documents the seam resolves (J18).
        #expect(CollectionGeneratedBlockType.allCases.filter { !$0.listsMembership } == [.noteOnTheText])
        // `.generated` is an authorable kind (unlike `.unrecognized`, which stays out).
        #expect(CollectionEntryKind.allCases.contains(.generated))
        #expect(!CollectionEntryKind.allCases.contains(.unrecognized))
        // An unknown raw value degrades to nil, never to some other block type.
        #expect(CollectionGeneratedBlockType(rawValue: "starCharts") == nil)
    }

    @Test("Resolver generated blocks: placeable anywhere, identical in preview and export, real rows resolve (degrading to fallbacks without an index), unknown block types are skipped")
    @MainActor
    func resolverGeneratedBlockResolution() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()   // no downloadManager/pipeline — resolution is read-only

        let coll = Collection(name: "Apparatus")
        context.insert(coll)

        // Front-placed chronology, a heading, a document, then a back-placed
        // bibliography — proving placement is positional, not fixed.
        let chron = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        chron.entryKind = .generated
        chron.generatedBlockType = CollectionGeneratedBlockType.chronology.rawValue
        let h = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 1)
        h.entryKind = .heading
        h.text = "Part I"
        let d = CollectionEntry(collectionId: coll.id, documentId: "d3", volumeId: "appvol", sortOrder: 2)
        let bib = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 3)
        bib.entryKind = .generated
        bib.generatedBlockType = CollectionGeneratedBlockType.bibliography.rawValue
        // A block type from a newer build: skipped at resolve, never junk output.
        let future = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 4)
        future.entryKind = .generated
        future.generatedBlockType = "starCharts"
        // A malformed generated entry with no type at all: likewise skipped.
        let typeless = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 5)
        typeless.entryKind = .generated

        let entries = [chron, h, d, bib, future, typeless]
        for entry in entries {
            entry.collection = coll
            context.insert(entry)
        }
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let preview = try await resolver.resolve(
            collection: coll, entries: entries, allNotes: [], purpose: .preview)
        #expect(preview.map(kindLabel) == ["generated", "heading", "document", "generated"])

        guard case .generated(let first) = preview[0],
              case .generated(let last) = preview[3] else {
            Issue.record("expected generated items at positions 0 and 3")
            return
        }
        #expect(first.type == .chronology)
        #expect(first.title == CollectionGeneratedBlockType.chronology.displayName)
        // No indexing pipeline in this AppState: the document has no date, so the
        // chronology degrades to the trailing "Undated" group — never an empty section.
        #expect(!first.rows.isEmpty)
        #expect(first.rows.first?.text == "Undated")
        #expect(first.rows.last?.indentLevel == 1)
        #expect(last.type == .bibliography)
        // Unknown volume: the bibliography names it by its id, the short form's fallback, and the document under it by
        // its number (L54, the Bibliography by volume; until then one "volumeId/documentId" citation).
        #expect(last.rows.map(\.text) == ["appvol", "Document 3"])
        #expect(last.rows.map(\.indentLevel) == [0, 1] && last.rows.allSatisfy { $0.url == nil })

        // Block resolution is read-only and purpose-independent: an export resolve
        // renders the identical blocks (no downloads, no generation involved).
        let export = try await resolver.resolve(
            collection: coll, entries: entries, allNotes: [], purpose: .export)
        #expect(export.map(kindLabel) == preview.map(kindLabel))
        if case .generated(let exportFirst) = export[0] {
            #expect(exportFirst.rows.map(\.text) == first.rows.map(\.text))
        } else {
            Issue.record("export items[0] should be a generated block")
        }
    }

    /// Since L54 the block cites each volume once, through the data source's `volumeCitation(volumeId:)`, linked to its
    /// page, and lists its documents under it by number (the Collections design's A10): until then each document was a
    /// full citation of its own, through `citation(volumeId:documentId:printedNumber:)`, in the same order.
    @Test("Bibliography block: dedupes by document key, sorts by volume then document number (series order), each volume cited once through the data source")
    @MainActor
    func generatedBibliographyBlock() async {
        var fixture = FixtureBlockDataSource()
        fixture.volumeCitations = ["v1": "Volume One.", "v2": "Volume Two."]
        // Duplicated membership + shuffled order: dedupe by key, then series order —
        // volume id first, numeric document number within it (d10 after d2, never
        // lexicographic), non-numeric ids after the numbered documents.
        let documents: [(volumeId: String, documentId: String)] = [
            ("v2", "d2"), ("v1", "d10"), ("v1", "app1"), ("v1", "d2"), ("v1", "d10"),
        ]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .bibliography, documents: documents, dataSource: fixture)
        #expect(block.title == CollectionGeneratedBlockType.bibliography.displayName)
        #expect(block.rows.map(\.text) == [
            "Volume One.", "Document 2", "Document 10", "Document app1",
            "Volume Two.", "Document 2",
        ])
        #expect(block.rows.map(\.indentLevel) == [0, 1, 1, 1, 0, 1])
        #expect(block.rows.map(\.url) == ["https://history.state.gov/historicaldocuments/v1", nil, nil, nil,
                                         "https://history.state.gov/historicaldocuments/v2", nil])
    }

    @Test("Chronology block: date order with precision-honest labels and ranges, citations as secondary text, undated documents in a trailing indented group")
    @MainActor
    func generatedChronologyBlock() async {
        var fixture = FixtureBlockDataSource()
        fixture.citations = ["v1/d1": "Cite 1", "v1/d2": "Cite 2",
                             "v1/d3": "Cite 3", "v1/d4": "Cite 4", "v1/d5": "Cite 5"]
        fixture.dates = [
            "v1/d1": DocumentDateMetadata(dateISO: "1969-02-15", dateISOMax: nil,
                                          precision: .day, certainty: nil),
            "v1/d2": DocumentDateMetadata(dateISO: "1969-01-01", dateISOMax: nil,
                                          precision: .year, certainty: nil),
            "v1/d4": DocumentDateMetadata(dateISO: "1968-12-01", dateISOMax: nil,
                                          precision: .day, certainty: nil),
            "v1/d5": DocumentDateMetadata(dateISO: "1969-03-01", dateISOMax: "1969-04-30",
                                          precision: .month, certainty: nil),
        ]
        // d3 has no date row → the Undated group.
        let documents: [(volumeId: String, documentId: String)] =
            [("v1", "d1"), ("v1", "d2"), ("v1", "d3"), ("v1", "d4"), ("v1", "d5")]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .chronology, documents: documents, dataSource: fixture)

        // 4 dated rows in date order, then the Undated heading + 1 indented document.
        #expect(block.rows.count == 6)
        #expect(block.rows[0].secondaryText == "Cite 4")   // 1968-12-01
        #expect(block.rows[0].text.contains("1968"))
        #expect(block.rows[1].text == "1969")              // year precision — never "January 1"
        #expect(block.rows[1].secondaryText == "Cite 2")
        #expect(block.rows[2].secondaryText == "Cite 1")   // 1969-02-15
        #expect(block.rows[3].text.contains("–"))          // month-precision range
        #expect(block.rows[3].secondaryText == "Cite 5")
        #expect(block.rows[4].text == "Undated")
        #expect(block.rows[5].text == "Cite 3")
        #expect(block.rows[5].indentLevel == 1)
    }

    @Test("Sources & Archives block: groups document_sources by archival collection, enriches with the bundled NARA resolution, lists referencing documents at indent 1")
    @MainActor
    func generatedArchivalSourcesBlock() async {
        typealias Record = CollectionGeneratedBlocks.SourceRecord
        var fixture = FixtureBlockDataSource()
        fixture.sources = [
            Record(volumeId: "v1", documentId: "d1", repository: nil, recordGroup: "59",
                   lotFile: "64 D 199", seriesName: "Conference Files", rawText: "raw a"),
            Record(volumeId: "v1", documentId: "d2", repository: nil, recordGroup: "59",
                   lotFile: "64 D 199", seriesName: "Conference Files", rawText: "raw b"),
            Record(volumeId: "v2", documentId: "d3", repository: "Truman Library",
                   recordGroup: nil, lotFile: nil, seriesName: nil, rawText: "raw c"),
        ]
        fixture.links = ["59|64 D 199": CollectionGeneratedBlocks.ArchivalLink(
            title: "Conference Files, 1949–1963",
            urlString: "https://catalog.archives.gov/id/123")]
        let documents: [(volumeId: String, documentId: String)] =
            [("v1", "d1"), ("v1", "d2"), ("v2", "d3"), ("v2", "d4")]  // d4 has no source row

        let block = await CollectionGeneratedBlocks.resolve(
            type: .archivalSources, documents: documents, dataSource: fixture)
        // Two groups sorted by label; members follow at indent 1 in collection order,
        // volume-qualified because the membership spans two volumes.
        #expect(block.rows.map(\.text) == [
            "Conference Files, Lot 64 D 199, RG 59",
            "Document 1 (v1)", "Document 2 (v1)",
            "Truman Library",
            "Document 3 (v2)",
        ])
        #expect(block.rows[0].secondaryText == "Conference Files, 1949–1963")
        #expect(block.rows[0].url == "https://catalog.archives.gov/id/123")
        #expect(block.rows.map(\.indentLevel) == [0, 1, 1, 0, 1])
        #expect(block.rows[3].secondaryText == nil)   // repository-only: no NARA match
        #expect(block.rows[3].url == nil)
    }

    /// `document_sources.record_group` stores two forms, and the fixture above uses the rarer
    /// one. Where a citation *names* its record group the parser captures a bare `"59"`; where
    /// it names none — a decimal file number does not — the parser **infers** one and writes
    /// the literal `"RG-59"`. Measured on the owner's index, the prefixed form is 93% of the
    /// corpus's export groups, so this is the shape the block almost always renders.
    ///
    /// Interpolating it after the label's literal `"RG "` printed **"RG RG-59"**. Source
    /// Explorer hit the identical bug and patched it (`SourceExplorerView.swift:466`); this
    /// surface never got the fix.
    @Test("Archival Sources block: the parser's RG- prefix is not doubled in the row label")
    @MainActor
    func generatedArchivalSourcesRecordGroupPrefix() async {
        typealias Record = CollectionGeneratedBlocks.SourceRecord
        var fixture = FixtureBlockDataSource()
        fixture.sources = [
            // The inferred form, as a lot-less decimal citation stores it.
            Record(volumeId: "v1", documentId: "d1", repository: "Department of State",
                   recordGroup: "RG-59", lotFile: nil,
                   seriesName: "740.00119 (Potsdam)/5-2446", rawText: "raw a"),
            // The captured form, for the same record group — both must render identically.
            Record(volumeId: "v1", documentId: "d2", repository: "Department of State",
                   recordGroup: "59", lotFile: nil,
                   seriesName: "740.00119 (Potsdam)/5-2446", rawText: "raw b"),
            // RG-256 exercises a second group number, so the fix cannot be a "59" special case.
            Record(volumeId: "v1", documentId: "d3", repository: nil,
                   recordGroup: "RG-256", lotFile: nil, seriesName: "Paris Peace Conf. 180.03101",
                   rawText: "raw c"),
        ]
        let documents: [(volumeId: String, documentId: String)] =
            [("v1", "d1"), ("v1", "d2"), ("v1", "d3")]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .archivalSources, documents: documents, dataSource: fixture)

        let labels = block.rows.filter { $0.indentLevel == 0 }.map(\.text)
        #expect(!labels.contains { $0.contains("RG RG-") },
                "the doubled prefix is back: \(labels)")
        #expect(labels.contains("740.00119 (Potsdam)/5-2446, RG 59, Department of State"))
        #expect(labels.contains("Paris Peace Conf. 180.03101, RG 256"))
        // The two spellings of RG 59 still group separately — `groupKey` keys on the stored
        // value, which this change deliberately does not touch — but they now READ the same.
        #expect(labels.filter { $0.hasPrefix("740.00119") }.count == 2)
        #expect(Set(labels.filter { $0.hasPrefix("740.00119") }).count == 1,
                "both spellings must render to one identical label")
        // And no row carries a record-group catalog link any more (N-5 follow-up, decision C).
        #expect(block.rows.allSatisfy { $0.url == nil },
                "a document citation must not link to its whole record group")
    }

    @Test("Persons Index block: reuses the rollup identities, applies the >=2-of->=4 threshold (>=1 for small collections), alphabetical with document-number reference lists")
    @MainActor
    func generatedPersonsIndexThreshold() async {
        typealias Mention = CollectionGeneratedBlocks.PersonMention
        var fixture = FixtureBlockDataSource()
        fixture.mentions = [
            Mention(identityKey: "r1", name: "Alice", description: "Secretary of State",
                    role: nil, volumeId: "v1", documentId: "d1"),
            Mention(identityKey: "r1", name: "Alice", description: "Secretary of State",
                    role: nil, volumeId: "v1", documentId: "d2"),
            Mention(identityKey: "r1", name: "Alice", description: "Secretary of State",
                    role: nil, volumeId: "v1", documentId: "d3"),
            Mention(identityKey: "r2", name: "Bob", description: nil,
                    role: "diplomat", volumeId: "v1", documentId: "d2"),
            Mention(identityKey: "r2", name: "Bob", description: nil,
                    role: "diplomat", volumeId: "v1", documentId: "d4"),
            Mention(identityKey: "r3", name: "Carol", description: nil,
                    role: nil, volumeId: "v1", documentId: "d3"),
        ]
        let four: [(volumeId: String, documentId: String)] =
            [("v1", "d1"), ("v1", "d2"), ("v1", "d3"), ("v1", "d4")]

        // ≥ 4 documents → threshold 2: Carol (one mention) is filtered out.
        let block = await CollectionGeneratedBlocks.resolve(
            type: .personsIndex, documents: four, dataSource: fixture)
        #expect(block.rows.map(\.text) == ["Alice", "Bob"])
        #expect(block.rows[0].secondaryText == "Secretary of State — Documents 1, 2, 3")
        #expect(block.rows[1].secondaryText == "diplomat — Documents 2, 4")

        // 3 documents → threshold 1: every mentioned identity appears; Bob's list is
        // restricted to the membership and a single reference reads "Document N".
        let three = Array(four.prefix(3))
        let small = await CollectionGeneratedBlocks.resolve(
            type: .personsIndex, documents: three, dataSource: fixture)
        #expect(small.rows.map(\.text) == ["Alice", "Bob", "Carol"])
        #expect(small.rows[1].secondaryText == "diplomat — Document 2")
    }

    @Test("Thematic Index block: notes+assignments tag union intersected with the membership, alphabetical, tags reaching no collection document are skipped")
    @MainActor
    func generatedThematicIndexBlock() async {
        typealias Tag = CollectionGeneratedBlocks.TagRecord
        var fixture = FixtureBlockDataSource()
        fixture.tags = [
            Tag(name: "Zebra", documents: [("v1", "d1")]),
            Tag(name: "Trade", documents: [("v1", "d2"), ("v1", "d1"), ("v9", "d9")]),
            Tag(name: "Unused", documents: [("v9", "d9")]),   // no overlap → skipped
        ]
        let documents: [(volumeId: String, documentId: String)] = [("v1", "d1"), ("v1", "d2")]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .thematicIndex, documents: documents, dataSource: fixture)
        // Alphabetical tags; members at indent 1 in collection order (d1 before d2 even
        // though the tag's own reach lists d2 first); single volume → bare numbers.
        #expect(block.rows.map(\.text) ==
                ["Trade", "Document 1", "Document 2", "Zebra", "Document 1"])
        #expect(block.rows.map(\.indentLevel) == [0, 1, 1, 0, 1])
    }

    /// Over the lists the seam resolves (`listsMembership`), not every block type (L58; J18): the Note on the Text
    /// prints nothing where it has nothing to say, never *Nothing to list* (`NoteOnTheTextTests` holds it).
    @Test("Empty blocks: every list degrades to the single localized nothing-to-list row — never an empty section")
    @MainActor
    func generatedBlockEmptyStates() async {
        let fixture = FixtureBlockDataSource()
        // Empty membership: all five lists.
        for type in CollectionGeneratedBlockType.allCases where type.listsMembership {
            let block = await CollectionGeneratedBlocks.resolve(
                type: type, documents: [], dataSource: fixture)
            #expect(block.rows.count == 1)
            #expect(block.rows[0].text == CollectionGeneratedBlocks.emptyRowText)
            #expect(block.rows[0].indentLevel == 0 && block.rows[0].url == nil)
        }
        // Non-empty membership but no backing data: the data-driven blocks (sources,
        // persons, tags) still fall back to the same row.
        let documents: [(volumeId: String, documentId: String)] = [("v1", "d1")]
        for type in [CollectionGeneratedBlockType.archivalSources, .personsIndex, .thematicIndex] {
            let block = await CollectionGeneratedBlocks.resolve(
                type: type, documents: documents, dataSource: fixture)
            #expect(block.rows.map(\.text) == [CollectionGeneratedBlocks.emptyRowText])
        }
    }

    @Test("Persons Index determinism: distinct identities sharing a canonical name keep a stable order — identity key breaks the tie, launch after launch")
    @MainActor
    func generatedPersonsIndexTieBreak() async {
        typealias Mention = CollectionGeneratedBlocks.PersonMention
        var fixture = FixtureBlockDataSource()
        // Two DISTINCT rollups with the same canonical name — routine at FRUS scale —
        // plus a differently named identity proving names still sort first.
        fixture.mentions = [
            Mention(identityKey: "r9", name: "John Smith", description: "the ambassador",
                    role: nil, volumeId: "v1", documentId: "d1"),
            Mention(identityKey: "r2", name: "John Smith", description: "the admiral",
                    role: nil, volumeId: "v1", documentId: "d2"),
            Mention(identityKey: "r5", name: "Alice", description: nil,
                    role: nil, volumeId: "v1", documentId: "d1"),
        ]
        let documents: [(volumeId: String, documentId: String)] = [("v1", "d1"), ("v1", "d2")]
        // Dictionary iteration order is seeded per launch and `sorted(by:)` is not
        // stable, so equal-named rows would swap between runs without the key
        // tie-break. Resolve repeatedly — the order must be identical every time:
        // name first, then identityKey ("r2" < "r9").
        for _ in 0..<8 {
            let block = await CollectionGeneratedBlocks.resolve(
                type: .personsIndex, documents: documents, dataSource: fixture)
            #expect(block.rows.map(\.text) == ["Alice", "John Smith", "John Smith"])
            #expect(block.rows[1].secondaryText?.hasPrefix("the admiral") == true)
            #expect(block.rows[2].secondaryText?.hasPrefix("the ambassador") == true)
        }
    }

    @Test("NativeFormat generated blocks: any block forces v2; only the TYPE serializes (never rows); round-trip reconstructs; an unknown block-type string imports inert and re-exports intact")
    @MainActor
    func nativeGeneratedBlockRoundTrip() throws {
        let container = try ModelContainer.makeTestContainer()
        let sourceCtx = ModelContext(container)

        let coll = Collection(name: "Indexed")
        sourceCtx.insert(coll)
        let entry = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        entry.entryKind = .generated
        entry.generatedBlockType = CollectionGeneratedBlockType.personsIndex.rawValue
        entry.collection = coll
        sourceCtx.insert(entry)
        try sourceCtx.save()

        func makeFile() -> FRUSCollectionFile {
            NativeCollectionSerializer.makeFile(
                from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        }

        // Write-minimum can't apply once a generated entry exists: the file is v2, so
        // a v1-only reader never sees the kind; the floor stays 1 (degradable).
        let file = makeFile()
        #expect(file.formatVersion == 2)
        #expect(file.minimumReaderVersion == 1)
        let fileEntry = try #require(file.entries.first)
        #expect(fileEntry.kind == "generated")
        #expect(fileEntry.generatedBlockType == "personsIndex")

        // Only the TYPE serializes — no rows key exists in the schema, and the encoded
        // JSON carries nothing but kind + generatedBlockType for this entry.
        let json = String(decoding: try NativeCollectionSerializer.encode(file), as: UTF8.self)
        #expect(!json.contains("\"rows\""))

        // Round-trip onto a fresh store reconstructs the generated entry.
        let destContainer = try ModelContainer.makeTestContainer()
        let destCtx = ModelContext(destContainer)
        let imported = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(Data(json.utf8)), into: destCtx)
        try destCtx.save()
        let importedEntry = try #require((imported.documentEntries ?? []).first)
        #expect(importedEntry.entryKind == .generated)
        #expect(importedEntry.generatedBlockType == "personsIndex")

        // Deleting the block restores the v1 write-minimum (nothing else v2 here).
        sourceCtx.delete(entry)
        try sourceCtx.save()
        #expect(makeFile().formatVersion == 1)

        // Tolerant reader: an unknown generatedBlockType STRING (a future writer's
        // vocabulary) imports as an INERT generated entry — placement preserved,
        // skipped at resolve (see resolverGeneratedBlockResolution) — never dropped
        // and never misread; an unknown entry KIND is still skipped (Phase 1 rule).
        let futureJSON = Data(#"{"format":"fruscollection","formatVersion":2,"minimumReaderVersion":1,"name":"F","composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation","applyHighlights":false,"includeNotes":true,"includeWordCloud":false},"entries":[{"kind":"hologram","text":"x"},{"kind":"generated","generatedBlockType":"starCharts"},{"kind":"generated","generatedBlockType":"bibliography"}]}"#.utf8)
        let futureImport = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(futureJSON), into: destCtx)
        try destCtx.save()
        let futureEntries = (futureImport.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        try #require(futureEntries.count == 2)             // hologram skipped, both blocks kept
        #expect(futureEntries[0].entryKind == .generated)
        #expect(futureEntries[0].generatedBlockType == "starCharts")   // raw string preserved
        #expect(futureEntries[1].generatedBlockType == "bibliography")

        // Re-exporting the imported collection keeps the unknown block intact — the
        // inert entry round-trips rather than silently vanishing from shared files.
        let reExport = NativeCollectionSerializer.makeFile(
            from: futureImport, includeNotes: false, resolveNoteTexts: { _ in [] })
        #expect(reExport.formatVersion == 2)
        #expect(reExport.entries.map(\.generatedBlockType) == ["starCharts", "bibliography"])
    }

    @Test("Move engine: generated entries move as single rows (like prose) and travel inside their section's block")
    func generatedMovesLikeProse() {
        // Model-backed: [H A, generated, doc, H B, doc] — dragging H A to the end takes
        // its generated block and document along as one block.
        let hA = outlineEntry(kind: .heading, level: 1, order: 0, text: "A")
        let gen = outlineEntry(kind: .generated, order: 1, text: nil)
        gen.generatedBlockType = CollectionGeneratedBlockType.thematicIndex.rawValue
        let d1 = outlineEntry(kind: .document, order: 2)
        let hB = outlineEntry(kind: .heading, level: 1, order: 3, text: "B")
        let d2 = outlineEntry(kind: .document, order: 4)
        let entries = [hA, gen, d1, hB, d2]

        let sectionMove = CollectionOutline.applyingMove(entries, fromIndex: 0, toOffset: 5)
        #expect(sectionMove?.map(\.generatedBlockType) == [nil, nil, nil, "thematicIndex", nil])
        #expect(sectionMove?.map(\.text) == [Optional("B"), nil, Optional("A"), nil, nil])

        // The generated entry itself moves as a single row (non-heading), dropped at
        // the very end, past H B's document.
        let rowMove = CollectionOutline.applyingMove(entries, fromIndex: 1, toOffset: 5)
        #expect(rowMove?.map(\.generatedBlockType) == [nil, nil, nil, nil, "thematicIndex"])
        // Self-drop is a no-op, exactly like prose/document rows.
        #expect(CollectionOutline.applyingMove(entries, fromIndex: 1, toOffset: 2) == nil)

        // The editors' post-move tail applies unchanged: reindex leaves 0..n.
        for (i, e) in (rowMove ?? []).enumerated() { e.sortOrder = i }
        #expect(rowMove?.map(\.sortOrder) == [0, 1, 2, 3, 4])
    }

    @Test("Smart path resolves generated blocks: front matter before the smart items, back matter after; fullRefs keeps block membership at the FULL result set under a preview cap; unknown types skipped")
    @MainActor
    func smartPathResolvesGeneratedBlocks() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()

        let coll = Collection(name: "Smart Apparatus")
        coll.savedSearchId = UUID()   // smart; resolveSmartItems itself is search-free
        context.insert(coll)
        let chron = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        chron.entryKind = .generated
        chron.generatedBlockType = CollectionGeneratedBlockType.chronology.rawValue
        let bib = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 1)
        bib.entryKind = .generated
        bib.generatedBlockType = CollectionGeneratedBlockType.bibliography.rawValue
        // A newer build's block type: skipped on the smart path too, never junk.
        let future = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 2)
        future.entryKind = .generated
        future.generatedBlockType = "starCharts"
        for entry in [chron, bib, future] {
            entry.collection = coll
            context.insert(entry)
        }
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        typealias Ref = CollectionContentResolver.SmartDocumentRef
        let refs = [Ref(documentId: "d1", volumeId: "smartvol", sortOrder: 0),
                    Ref(documentId: "d2", volumeId: "smartvol", sortOrder: 1)]

        // Full resolve: chronology (front matter) frames the smart documents with the
        // bibliography (back matter) — the smart-collection Apparatus wiring the
        // editors' ungated menu and the manuals promise.
        let items = await resolver.resolveSmartItems(refs, collection: coll, allNotes: [])
        #expect(items.map(kindLabel) == ["generated", "document", "document", "generated"])
        guard case .generated(let front) = items[0],
              case .generated(let back) = items[3] else {
            Issue.record("expected generated items framing the smart documents")
            return
        }
        #expect(front.type == .chronology)
        #expect(back.type == .bibliography)
        // Block membership is the smart result set: the volume by its id (no manifest volume metadata in tests) and
        // both documents under it (L54, the Bibliography by volume; until then two fallback citations).
        #expect(back.rows.map(\.text) == ["smartvol", "Document 1", "Document 2"])

        // Capped preview: per-document resolution sees only the first ref, but blocks
        // (fed fullRefs) still reflect the FULL result set — matching the export.
        let capped = await resolver.resolveSmartItems(
            Array(refs.prefix(1)), collection: coll, allNotes: [], fullRefs: refs)
        #expect(capped.map(kindLabel) == ["generated", "document", "generated"])
        if case .generated(let cappedBack) = capped[2] {
            #expect(cappedBack.rows.map(\.text) == ["smartvol", "Document 1", "Document 2"])
        } else {
            Issue.record("expected the back-matter bibliography in the capped resolve")
        }
    }

    @Test("Preview cap: generated entries survive the cap wherever they sit — documents and headings past the cap stay excluded")
    @MainActor
    func previewCapKeepsGeneratedEntries() {
        var entries: [CollectionEntry] = []
        let chron = outlineEntry(kind: .generated, order: 0)
        chron.generatedBlockType = CollectionGeneratedBlockType.chronology.rawValue
        entries.append(chron)
        for i in 1...25 { entries.append(outlineEntry(kind: .document, order: i)) }
        entries.append(outlineEntry(kind: .heading, level: 1, order: 26, text: "Past the cap"))
        let bib = outlineEntry(kind: .generated, order: 27)
        bib.generatedBlockType = CollectionGeneratedBlockType.bibliography.rawValue
        entries.append(bib)

        let capped = CollectionPreviewView.capEntries(entries, cap: 20)
        // Front-matter block + first 20 documents + the trailing back-matter block —
        // where addGeneratedEntry default-inserts it. The 5 documents and the heading
        // past the cap are excluded, exactly as before.
        #expect(capped.count == 22)
        #expect(capped.first?.entryKind == .generated)
        #expect(capped.filter { $0.entryKind == .document }.count == 20)
        #expect(!capped.contains { $0.entryKind == .heading })
        #expect(capped.last?.entryKind == .generated)
        #expect(capped.last?.generatedBlockType
                == CollectionGeneratedBlockType.bibliography.rawValue)
    }

    @Test("DOCX generated rows: the citation formatter's _…_ series-title markers render as italic runs — never literal underscores (hyperlink and secondary runs included)")
    @MainActor
    func docxGeneratedRowItalics() async throws {
        let block = CollectionGeneratedBlock(
            type: .bibliography,
            title: "Bibliography",
            rows: [
                CollectionGeneratedRow(
                    text: "_Foreign Relations of the United States_, 1969–1976, Volume I, Document 5"),
                CollectionGeneratedRow(
                    text: "Linked Collection",
                    secondaryText: "See _Foreign Relations_ series",
                    url: "https://catalog.archives.gov/id/1"),
            ])
        let url = try await DocxCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Italics", note: nil),
            items: [.generated(block)])
        let docx = try Data(contentsOf: url)
        func docxContains(_ s: String) -> Bool { docx.range(of: Data(s.utf8)) != nil }
        // The marked span became a real italic run…
        #expect(docxContains(
            "<w:rPr><w:i/></w:rPr><w:t xml:space=\"preserve\">Foreign Relations of the United States</w:t>"))
        // …the hyperlink row keeps the Hyperlink rStyle on its runs…
        #expect(docxContains(
            "<w:rStyle w:val=\"Hyperlink\"/></w:rPr><w:t xml:space=\"preserve\">Linked Collection</w:t>"))
        // …the secondary text's marked span is italic alongside its gray/small rPr…
        #expect(docxContains(
            "<w:i/></w:rPr><w:t xml:space=\"preserve\">Foreign Relations</w:t>"))
        // …and no literal underscore-wrapped series title survives anywhere.
        #expect(!docxContains("_Foreign Relations"))
    }

    @Test("PDF generated rows: a single row taller than a full page continues onto following pages instead of being clipped below the media box")
    @MainActor
    func pdfGeneratedRowContinuation() async throws {
        // A persons-index-shaped row whose volume-qualified reference list far
        // exceeds one page at the row's 9-pt secondary size.
        let refList = (1...2000).map { "\($0) (frus1969-76v\($0 % 10))" }
            .joined(separator: ", ")
        let block = CollectionGeneratedBlock(
            type: .personsIndex,
            title: "Persons Index",
            rows: [CollectionGeneratedRow(text: "Smith, John",
                                          secondaryText: "Documents " + refList + ", ZZZTAIL")])
        let url = try await PDFCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Overflow", note: nil),
            items: [.generated(block)])
        let pdf = try Data(contentsOf: url)
        let document = try #require(PDFDocument(data: pdf))
        let text = (0..<document.pageCount)
            .compactMap { document.page(at: $0)?.string }
            .joined(separator: "\n")
        #expect(text.contains("Smith, John"))
        // The tail of the overtall row made it onto a page (pre-fix it was drawn into
        // a rect extending below the media box and clipped away by viewers).
        #expect(text.contains("ZZZTAIL"))
        // And the continuation actually spanned pages: cover + several flow pages.
        #expect(document.pageCount >= 3)
    }

    // MARK: - Outline editor engine tests (Authoring Phase 4, editor step)

    /// Structural shorthand for the pure move/collapse cores.
    private func ref(heading: Bool, level: Int = 1) -> CollectionOutline.StructuralRef {
        .init(isHeading: heading, level: level, bodyDepthOverride: nil)
    }

    @Test("Move engine: a heading drags its whole section; self-drops are refused; documents keep single-row moves; applyingMove + reindex leaves sortOrder 0..n")
    func outlineMoveEngine() {
        // 0:H-A  1:doc  2:doc  3:H-B  4:doc  5:H-B2(l2)  6:doc  7:H-C  8:doc
        let refs: [CollectionOutline.StructuralRef] = [
            ref(heading: true),  ref(heading: false), ref(heading: false),
            ref(heading: true),  ref(heading: false), ref(heading: true, level: 2),
            ref(heading: false), ref(heading: true),  ref(heading: false),
        ]

        // Section A (0..<3) dropped before H-C: B's whole section slides up.
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 0, toOffset: 7)
                == [3, 4, 5, 6, 0, 1, 2, 7, 8])
        // Section B (3..<7, including its level-2 subsection) dropped at the very top.
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 3, toOffset: 0)
                == [3, 4, 5, 6, 0, 1, 2, 7, 8])
        // The level-2 subsection (5..<7) moves as its own block, out past H-C.
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 5, toOffset: 8)
                == [0, 1, 2, 3, 4, 7, 5, 6, 8])
        // Dropping section B into its own range is forbidden — anywhere from its start
        // through the slot just past its end (which is also the no-op position).
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 3, toOffset: 3) == nil)
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 3, toOffset: 5) == nil)
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 3, toOffset: 7) == nil)
        // ...but one slot further actually moves it below H-C's row.
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 3, toOffset: 8)
                == [0, 1, 2, 7, 3, 4, 5, 6, 8])
        // A document moves as a single row with SwiftUI onMove semantics.
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 1, toOffset: 5)
                == [0, 2, 3, 4, 1, 5, 6, 7, 8])
        // Single-row no-ops: dropping onto itself or the slot just past it.
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 1, toOffset: 1) == nil)
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 1, toOffset: 2) == nil)
        // Out-of-range inputs are refused, never trap.
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 99, toOffset: 0) == nil)
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 0, toOffset: 99) == nil)

        // Model-backed wrapper: same move, then the editor's reindex leaves 0..n.
        let entries = [
            outlineEntry(kind: .heading,  level: 1, order: 0, text: "A"),
            outlineEntry(kind: .document, order: 1),
            outlineEntry(kind: .heading,  level: 1, order: 2, text: "B"),
            outlineEntry(kind: .document, order: 3),
        ]
        let moved = CollectionOutline.applyingMove(entries, fromIndex: 0, toOffset: 4)
        #expect(moved?.map(\.text) == [Optional("B"), nil, Optional("A"), nil])
        for (i, e) in (moved ?? []).enumerated() { e.sortOrder = i }
        #expect(moved?.map(\.sortOrder) == [0, 1, 2, 3])
        // A heading dropped into its own section leaves the model untouched.
        #expect(CollectionOutline.applyingMove(entries, fromIndex: 2, toOffset: 3) == nil)
    }

    @Test("Move engine: the editors' post-move tail (reindex THEN normalize) persists resolved levels — a level-2 section dragged to the top is written back at level 1")
    func outlineMoveThenReindexThenNormalize() throws {
        // Regression guard for the macOS Phase 4 review fix: normalize linearizes by
        // `sortOrder`, so running it BEFORE reindexing sees the stale pre-move order,
        // silently no-ops, and lets the orphan level persist (the section would then
        // re-nest under a sibling on a later drag). Both editors must reindex first.
        // 0:H-A(1)  1:doc  2:H-B(1)  3:H-C(2)  4:doc — drag H-C's section to the top.
        let hA = outlineEntry(kind: .heading, level: 1, order: 0, text: "A")
        let d1 = outlineEntry(kind: .document, order: 1)
        let hB = outlineEntry(kind: .heading, level: 1, order: 2, text: "B")
        let hC = outlineEntry(kind: .heading, level: 2, order: 3, text: "C")
        let d2 = outlineEntry(kind: .document, order: 4)

        let reordered = try #require(CollectionOutline.applyingMove(
            [hA, d1, hB, hC, d2], fromIndex: 3, toOffset: 0))
        // H-C's section (the heading + the trailing doc) leads the new order.
        #expect(reordered.map(\.text) == [Optional("C"), nil, Optional("A"), nil, Optional("B")])

        // The shared mutation tail, in the editors' order: reindex sortOrder 0..n FIRST,
        // then normalize against the now-current order.
        for (i, entry) in reordered.enumerated() { entry.sortOrder = i }
        CollectionOutline.normalize(reordered)

        // H-C now opens the outline, so its stored level must be written back to 1 —
        // not left at the stale 2 the reversed (normalize-first) order preserved.
        #expect(hC.level == 1)
        #expect(hA.level == 1)
        #expect(hB.level == 1)
    }

    @Test("Indent/outdent: the section shifts as a unit (descendant headings included), clamps at the cap, and normalize keeps the invariants")
    func outlineIndentOutdentSectionShift() {
        // 0:H-A(1)  1:H-B(1)  2:H-B2(2)  3:doc  4:H-C(1)
        let hA = outlineEntry(kind: .heading, level: 1, order: 0, text: "A")
        let hB = outlineEntry(kind: .heading, level: 1, order: 1, text: "B")
        let hB2 = outlineEntry(kind: .heading, level: 2, order: 2, text: "B2")
        let doc = outlineEntry(kind: .document, order: 3)
        let hC = outlineEntry(kind: .heading, level: 1, order: 4, text: "C")
        let entries = [hA, hB, hB2, doc, hC]

        // Indent B: B and its descendant B2 shift together (1→2, 2→3).
        CollectionOutline.indentSection(at: 1, in: entries)
        #expect(hB.level == 2)
        #expect(hB2.level == 3)
        #expect(hA.level == 1)
        #expect(hC.level == 1)

        // Indent B again: forbidden — its predecessor A is level 1, so 2→3 would be an
        // orphan jump. canIndent gates it; a no-op.
        CollectionOutline.indentSection(at: 1, in: entries)
        #expect(hB.level == 2)
        #expect(hB2.level == 3)

        // Outdent B back down: the section shifts −1 as a unit (B 2→1, B2 3→2).
        CollectionOutline.outdentSection(at: 1, in: entries)
        #expect(hB.level == 1)
        #expect(hB2.level == 2)

        // Outdent at level 1 is a no-op; the first heading can never indent.
        CollectionOutline.outdentSection(at: 1, in: entries)
        #expect(hB.level == 1)
        CollectionOutline.indentSection(at: 0, in: entries)
        #expect(hA.level == 1)

        // Cap clamp: indenting a section whose deepest heading already sits at the cap
        // merges that heading up (A6 degradation — flattened, never corrupted).
        // 0:X(1)  1:Y(1)  2:Z(2)  3:W(3)
        let hX = outlineEntry(kind: .heading, level: 1, order: 0, text: "X")
        let hY = outlineEntry(kind: .heading, level: 1, order: 1, text: "Y")
        let hZ = outlineEntry(kind: .heading, level: 2, order: 2, text: "Z")
        let hW = outlineEntry(kind: .heading, level: 3, order: 3, text: "W")
        CollectionOutline.indentSection(at: 1, in: [hX, hY, hZ, hW])
        #expect(hY.level == 2)
        #expect(hZ.level == 3)
        #expect(hW.level == 3)   // clamped at maxLevel, merging up one step
    }

    @Test("Collapse derivation: a collapsed heading hides its section rows (heading stays); nested and non-heading collapse states are handled")
    func outlineCollapseDerivation() {
        // 0:H-A  1:doc  2:H-A2(l2)  3:doc  4:H-B  5:doc
        let refs: [CollectionOutline.StructuralRef] = [
            ref(heading: true),  ref(heading: false), ref(heading: true, level: 2),
            ref(heading: false), ref(heading: true),  ref(heading: false),
        ]
        // No collapse: everything visible.
        #expect(CollectionOutline.visibleIndices(refs, collapsedHeadingIndices: [])
                == [0, 1, 2, 3, 4, 5])
        // Collapsing A hides its whole section (the nested subsection included).
        #expect(CollectionOutline.visibleIndices(refs, collapsedHeadingIndices: [0])
                == [0, 4, 5])
        // Collapsing only the subsection hides just its row content.
        #expect(CollectionOutline.visibleIndices(refs, collapsedHeadingIndices: [2])
                == [0, 1, 2, 4, 5])
        // Collapsing both is the union; a non-heading index is ignored.
        #expect(CollectionOutline.visibleIndices(refs, collapsedHeadingIndices: [0, 2])
                == [0, 4, 5])
        #expect(CollectionOutline.visibleIndices(refs, collapsedHeadingIndices: [1, 99])
                == [0, 1, 2, 3, 4, 5])

        // Model-backed rows: keyed by entry id, carrying index + resolved depth.
        let hA = outlineEntry(kind: .heading, level: 1, order: 0, text: "A")
        let d1 = outlineEntry(kind: .document, order: 1)
        let hB = outlineEntry(kind: .heading, level: 1, order: 2, text: "B")
        let items = CollectionOutline.linearize([hA, d1, hB])
        let rows = CollectionOutline.visibleRows(in: items, collapsedHeadingIds: [hA.id])
        #expect(rows.map(\.index) == [0, 2])
        #expect(rows.map(\.id) == [hA.id, hB.id])
        #expect(rows.map(\.depth) == [1, 1])
        // A document id in the collapse set changes nothing (only headings collapse).
        let all = CollectionOutline.visibleRows(in: items, collapsedHeadingIds: [d1.id])
        #expect(all.map(\.index) == [0, 1, 2])
    }

    // MARK: - M3 title override (D4)

    @Test("M3 exportHeading and the contents rows: a non-empty titleOverride leads the heading and BOTH styles' rows, never alone (L34); unset falls back to citation-else-title")
    func m3ExportHeadingAndToC() {
        func row(_ doc: CollectionExportDocument, _ style: CollectionToCStyle) -> CollectionContentsRow {
            CollectionContentsRow.rows(for: [.document(doc)], style: style)[0]
        }
        // With an override: the heading and both styles' rows lead with it, and since L34 (#1998, J46)
        // the volume's heading stands under it after As published:, with the citation in Citation style.
        let overridden = CollectionExportDocument(
            documentId: "d1", volumeId: "v1", sortOrder: 0,
            title: "Vol I — d1", titleOverride: "Kennan's Long Telegram",
            bodyText: "", citation: "Telegram 511, Feb 22, 1946",
            header: "861.00/2-2246: Telegram", dateline: "Moscow, February 22, 1946")
        #expect(overridden.exportHeading == "Kennan's Long Telegram")
        #expect(row(overridden, .citation).text == "Kennan's Long Telegram")
        #expect(row(overridden, .citation).lines == ["As published: 861.00/2-2246: Telegram", "Telegram 511, Feb 22, 1946"])
        #expect(row(overridden, .headerAndDateline).text == "Kennan's Long Telegram")
        #expect(row(overridden, .headerAndDateline).lines
                == ["As published: 861.00/2-2246: Telegram — Moscow, February 22, 1946"])

        // Empty override string is treated as unset (write-on-clear → nil, but a stray "" degrades safely).
        let empty = CollectionExportDocument(
            documentId: "d1", volumeId: "v1", sortOrder: 0,
            title: "Vol I — d1", titleOverride: "", bodyText: "",
            citation: "Telegram 511")
        #expect(empty.exportHeading == "Telegram 511")
        #expect(row(empty, .citation).text == "Telegram 511" && row(empty, .citation).lines.isEmpty)

        // No override: the pre-M3 derivation (citation, else title), the heading's words and its dateline.
        let plain = CollectionExportDocument(
            documentId: "d1", volumeId: "v1", sortOrder: 0,
            title: "Vol I — d1", bodyText: "", citation: "Telegram 511",
            header: "The Header", dateline: "Moscow")
        #expect(plain.exportHeading == "Telegram 511")
        #expect(row(plain, .citation).text == "Telegram 511")
        #expect(row(plain, .headerAndDateline).text == "The Header — Moscow")
        // No citation, no override: title is the ultimate fallback.
        let bare = CollectionExportDocument(
            documentId: "d1", volumeId: "v1", sortOrder: 0,
            title: "Vol I — d1", bodyText: "")
        #expect(bare.exportHeading == "Vol I — d1")
        #expect(row(bare, .citation).text == "Vol I — d1")
    }

    @Test("M3 renderers: an entry's titleOverride shows in the HTML document heading AND its ToC entry; the DOCX heading carries it too; an unset override renders byte-identically to today")
    func m3RenderersShowOverride() async throws {
        let overridden = CollectionExportDocument(
            documentId: "d1", volumeId: "v1", sortOrder: 0,
            title: "Vol I — d1", titleOverride: "Kennan Long Telegram",
            bodyText: "Body.", citation: "Boring Citation 511")
        let items: [CollectionExportItem] = [.document(overridden)]
        let metadata = CollectionExportMetadata(name: "M3", note: nil)

        // HTML: both the ToC entry and the <h2> document heading carry the override, and the boring
        // citation never appears as a heading. Since L34 (J46, the design's §3.8) it prints under the
        // title as a line, the one opening the plan gives a titled document in every format.
        let html = CollectionItemHTMLRenderer().pageHTML(metadata: metadata, items: items)
        #expect(html.contains("<h2 class=\"doc-lead\">Kennan Long Telegram</h2>"))
        #expect(html.contains("<p class=\"doc-citation\">Boring Citation 511</p>"))
        #expect(!html.contains("class=\"doc-lead\">Boring Citation 511"))

        // DOCX: the stored-mode ZIP keeps document.xml uncompressed, so the heading text
        // appears verbatim in the archive bytes.
        let docxURL = try await DocxCollectionExporter().export(metadata: metadata, items: items)
        let docxData = try Data(contentsOf: docxURL)
        #expect(docxData.range(of: Data("Kennan Long Telegram".utf8)) != nil)

        // PDF: the export succeeds (glyphs are compressed; the exportHeading unit above
        // pins the value the PDF draws).
        let pdfURL = try await PDFCollectionExporter().export(metadata: metadata, items: items)
        #expect(try Data(contentsOf: pdfURL).prefix(4) == Data([0x25, 0x50, 0x44, 0x46]))

        // Unset override → byte-identical to the pre-M3 render (the citation heading).
        let plain = CollectionExportDocument(
            documentId: "d1", volumeId: "v1", sortOrder: 0,
            title: "Vol I — d1", bodyText: "Body.", citation: "Boring Citation 511")
        let plainHTML = CollectionItemHTMLRenderer()
            .pageHTML(metadata: metadata, items: [.document(plain)])
        #expect(plainHTML.contains("Boring Citation 511"))
        #expect(!plainHTML.contains("Kennan Long Telegram"))

        // M3 finding 2: the un-downloaded-volume *preview card* also honors the override —
        // an author who sets a title and previews a not-yet-downloaded document sees the
        // override in the card, matching the exported heading. With no override the card
        // still shows the citation (byte-identical to the pre-finding-2 behavior).
        var previewRenderer = CollectionItemHTMLRenderer()
        previewRenderer.citationOnlyVolumeIds = ["v1"]
        let cardHTML = previewRenderer.pageHTML(metadata: metadata, items: items)
        #expect(cardHTML.contains("<h2 class=\"doc-lead\">Kennan Long Telegram</h2>"))
        #expect(!cardHTML.contains("class=\"doc-lead\">Boring Citation 511"))
        let plainCardHTML = previewRenderer.pageHTML(metadata: metadata, items: [.document(plain)])
        #expect(plainCardHTML.contains("Boring Citation 511"))
    }

    @Test("M3 serialization: a non-empty titleOverride forces v2 and round-trips (export→import); an empty/absent override stays formatVersion 1 byte-identical to pre-M3; a v1 file with no key imports as nil (derived title)")
    func m3SerializationRoundTrip() throws {
        let container = try ModelContainer.makeTestContainer()
        let ctx = ModelContext(container)
        let coll = Collection(name: "Titled")
        ctx.insert(coll)
        let d = CollectionEntry(collectionId: coll.id, documentId: "d1", volumeId: "v1", sortOrder: 0)
        d.collection = coll
        ctx.insert(d)
        try ctx.save()

        func makeFile() -> FRUSCollectionFile {
            NativeCollectionSerializer.makeFile(
                from: coll, includeNotes: false, resolveNoteTexts: { _ in [] })
        }

        // Untouched: write-minimum v1, and the key is absent from the bytes.
        #expect(makeFile().formatVersion == 1)
        let v1Data = try NativeCollectionSerializer.encode(makeFile())
        #expect(!String(decoding: v1Data, as: UTF8.self).contains("titleOverride"))

        // An empty override is treated as unset — still v1, byte-identical to the above.
        d.titleOverride = ""
        #expect(makeFile().formatVersion == 1)
        #expect(try NativeCollectionSerializer.encode(makeFile()) == v1Data)

        // A non-empty override forces v2, floor stays 1, and the key carries the text.
        d.titleOverride = "Kennan Long Telegram"
        let file = makeFile()
        #expect(file.formatVersion == 2)
        #expect(file.minimumReaderVersion == 1)
        #expect(file.entries.first?.titleOverride == "Kennan Long Telegram")

        // encode → decode → apply reconstructs the override (it IS portable content).
        let data = try NativeCollectionSerializer.encode(file)
        let destCtx = ModelContext(try ModelContainer.makeTestContainer())
        let imported = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(data), into: destCtx)
        try destCtx.save()
        let importedEntry = try #require((imported.documentEntries ?? []).first)
        #expect(importedEntry.titleOverride == "Kennan Long Telegram")

        // Forward/backward compat: a pre-M3 v1 file with no titleOverride key imports as
        // nil → the derived title, never corrupts.
        let v1JSON = Data(#"{"format":"fruscollection","formatVersion":1,"name":"Old","composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation","applyHighlights":false,"includeNotes":true,"includeWordCloud":false},"entries":[{"kind":"document","documentId":"d1","volumeId":"v1"}]}"#.utf8)
        let old = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(v1JSON), into: destCtx)
        #expect((old.documentEntries ?? []).first?.titleOverride == nil)
    }
}

// MARK: - Resolver test doubles

/// Records `prepareVolumesForExport` calls instead of downloading/indexing, proving the
/// resolver's purpose gating: `.preview` must never reach the preparation step at all.
@MainActor
private final class PrepareVolumesSpyResolver: CollectionContentResolver {
    /// The volume-id set passed to each recorded preparation call, in call order.
    private(set) var preparedVolumeIdSets: [Set<String>] = []

    /// Records the call; performs no downloads or indexing.
    override func prepareVolumesForExport(_ neededVolumeIds: Set<String>) async {
        preparedVolumeIdSets.append(neededVolumeIds)
    }
}

/// Serialized invocation counter for observing test download-task calls.
private actor TransferCallCounter {
    /// Number of recorded invocations.
    private(set) var count = 0

    /// Records one invocation.
    func increment() { count += 1 }
}

// MARK: - Generated-block fixture data source (Phase 6)

/// Hermetic `CollectionGeneratedBlockDataSource`: canned answers keyed by
/// `"volumeId/documentId"`, no SQLite, no SwiftData, no bundle resources — so the
/// per-block resolution logic (dedupe, ordering, grouping, thresholds, enrichment)
/// is tested in isolation from the live stores.
@MainActor
private struct FixtureBlockDataSource: CollectionGeneratedBlockDataSource {
    /// Citation per document key; unlisted keys fall back to the key itself.
    var citations: [String: String] = [:]
    /// Date metadata per document key; unlisted keys are "undated".
    var dates: [String: DocumentDateMetadata] = [:]
    /// The corpus of `document_sources` rows (filtered to the requested documents).
    var sources: [CollectionGeneratedBlocks.SourceRecord] = []
    /// NARA resolutions keyed `"recordGroup|lotFile"` (empty string for nil).
    var links: [String: CollectionGeneratedBlocks.ArchivalLink] = [:]
    /// The corpus of rollup mentions (filtered to the requested documents).
    var mentions: [CollectionGeneratedBlocks.PersonMention] = []
    /// Every user tag with its full document reach.
    var tags: [CollectionGeneratedBlocks.TagRecord] = []
    /// The annotations file the blocks' line of coverage reads (L50); none by default, so no block prints a line and every
    /// block resolves as it did before L50.
    var volumeAnnotations: VolumeAnnotationsIndex? = nil
    /// Each volume's entry in the Bibliography (L54); a volume with none is named by its id.
    var volumeCitations: [String: String] = [:]

    /// The canned volume entry (L54).
    func volumeCitation(volumeId: String) -> String? { volumeCitations[volumeId] }

    /// The canned citation. The printed number is ignored here: this fixture's documents are
    /// all unindexed (``documentNumbers(for:)`` answers nothing); #1406's printed-number cases
    /// have their own conformer in `CitationFormatterTests.swift`.
    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        citations["\(volumeId)/\(documentId)"] ?? "\(volumeId)/\(documentId)"
    }

    func documentNumbers(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [String: String] { [:] }

    func dateMetadata(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [String: DocumentDateMetadata] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return dates.filter { keys.contains($0.key) }
    }

    func documentSources(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [CollectionGeneratedBlocks.SourceRecord] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return sources.filter { keys.contains("\($0.volumeId)/\($0.documentId)") }
    }

    func archivalResolution(recordGroup: String?, lotFile: String?)
        -> CollectionGeneratedBlocks.ArchivalLink? {
        links["\(recordGroup ?? "")|\(lotFile ?? "")"]
    }

    func personMentions(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [CollectionGeneratedBlocks.PersonMention] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return mentions.filter { keys.contains("\($0.volumeId)/\($0.documentId)") }
    }

    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { tags }
}

// MARK: - Export Parity (#960)

/// The three exporters against ONE fixture, pinned to the same block inventory.
///
/// ## Why this suite exists
/// The in-app preview **is** the HTML renderer (`CollectionPreviewView` assembles with
/// `CollectionItemHTMLRenderer.pageHTML`), so HTML matches the preview by construction —
/// and PDF and DOCX are independent re-implementations with nothing pinning them to it.
/// #960 measured the drift on a real export: DOCX silently dropped the word cloud (the
/// option was never read) and shipped an unpopulated TOC field; the PDF wasted a blank
/// page; and all three doubled the `Source:` label on post-1969 notes, the preview
/// included. Every rule here is one of those measured defects, generalized.
@Suite("Collection export parity — #960")
@MainActor
struct CollectionExportParityTests {

    // ── The fixture: every block the composer can ask for, in every format. ──

    private static func fixtureDocuments() -> [CollectionExportDocument] {
        // Body long enough to paginate in PDF, ending in trailing newlines — the shape
        // that produced the blank page: an overflow opens a fresh page and a
        // whitespace-only remainder draws nothing on it.
        let longBody = Array(repeating: "The negotiations proceeded through the autumn, "
            + "and each session returned to the question of the islands. ", count: 260)
            .joined() + "\n\n\n"
        return [
            CollectionExportDocument(
                documentId: "d1", volumeId: "frus1952-54v03", sortOrder: 0,
                title: "Memorandum by the Director",
                bodyText: longBody,
                citation: "Foreign Relations of the United States, 1952\u{2013}1954, "
                    + "United Nations Affairs, Volume III, Document 931.",
                historyStateGovURL: "https://history.state.gov/historicaldocuments/frus1952-54v03/d931",
                header: "Memorandum by the Director",
                sourceNoteText: "ODA files, lot 62 D 225, \u{201C}Trust Territory\u{201D}"),
            CollectionExportDocument(
                documentId: "d2", volumeId: "frus1977-80v22", sortOrder: 1,
                title: "Telegram From the Embassy in Australia",
                bodyText: "The Embassy reported on regional reactions.",
                citation: "Foreign Relations of the United States, 1977\u{2013}1980, "
                    + "Volume XXII, Document 288.",
                historyStateGovURL: "https://history.state.gov/historicaldocuments/frus1977-80v22/d288",
                header: "Telegram From the Embassy in Australia",
                // The post-1969 shape: the stored note ALREADY leads with the label.
                sourceNoteText: "Source: Washington National Records Center, RG 330, "
                    + "OSD Files: FRC 330\u{2013}86\u{2013}0054. Confidential."),
        ]
    }

    private static var options: CollectionExportOptions {
        var o = CollectionExportOptions()
        o.includeSourceNote = true
        o.includeWordCloud = true
        return o
    }

    private static let metadata = CollectionExportMetadata(
        name: "Parity Fixture", note: "Two documents, every shared block.")

    // ── 1. The block inventory: what one format carries, all three carry. ──

    @Test("Citation, URL, body, and source note reach every format")
    func sharedBlocksReachEveryFormat() async throws {
        let docs = Self.fixtureDocuments()
        let html = try String(contentsOf: try await HTMLCollectionExporter().export(
            metadata: Self.metadata, documents: docs, options: Self.options), encoding: .utf8)
        let docxData = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: Self.metadata, documents: docs, options: Self.options))
        let pdfText = try Self.pdfFullText(try await PDFCollectionExporter().export(
            metadata: Self.metadata, documents: docs, options: Self.options))

        let probes = ["Document 931", "Document 288",
                      "history.state.gov/historicaldocuments/frus1952-54v03/d931",
                      "regional reactions",
                      "ODA files, lot 62 D 225"]
        for probe in probes {
            #expect(html.contains(probe), "HTML lacks: \(probe)")
            #expect(docxData.range(of: Data(probe.utf8)) != nil, "DOCX lacks: \(probe)")
        }
        // PDF text extraction normalizes some punctuation; probe on stable substrings.
        for probe in ["Document 931", "Document 288", "regional reactions", "lot 62 D 225"] {
            #expect(pdfText.contains(probe), "PDF lacks: \(probe)")
        }
    }

    // ── 2. The word cloud: the option honoured by every format that was asked. ──

    @Test("includeWordCloud produces an image in every format")
    func wordCloudReachesEveryFormat() async throws {
        let docs = Self.fixtureDocuments()
        // The HTML and Word exporters are FRUSCoreKit's, and draw the cloud the app hands them: made here as
        // `ExportFormat.makeExporter()` makes them.
        let htmlExporter = try #require(ExportFormat.html.makeExporter())
        let html = try String(contentsOf: try await htmlExporter.export(
            metadata: Self.metadata, documents: docs, options: Self.options), encoding: .utf8)
        #expect(html.contains("data:image/png;base64,"), "HTML cloud missing")

        let pdfData = try Data(contentsOf: try await PDFCollectionExporter().export(
            metadata: Self.metadata, documents: docs, options: Self.options))
        #expect(pdfData.range(of: Data("/Subtype /Image".utf8)) != nil
                || pdfData.range(of: Data("/Subtype/Image".utf8)) != nil,
                "PDF cloud missing")

        let docxExporter = try #require(ExportFormat.docx.makeExporter())
        let docxURL = try await docxExporter.export(
            metadata: Self.metadata, documents: docs, options: Self.options)
        let docx = try Data(contentsOf: docxURL)
        #expect(docx.range(of: Data("word/media/".utf8)) != nil, """
            The DOCX carries no image at all: `includeWordCloud` is silently ignored \
            (DocxCollectionExporter never reads the option — #960 item 1). The user ticked \
            a box and nothing says it did nothing.
            """)
    }

    // ── 2b. The same, through the options the export sheet hands each exporter (#1585). ──

    /// `wordCloudReachesEveryFormat` sets the option itself, so it passed for seven weeks while
    /// the export sheet asked for the cloud of PDF and HTML only and no Word export from the app
    /// carried one. This drives what the sheet sends: `ExportFormat.exportOptions(for:)`, the
    /// call `ExportSheetView.runExport` makes, into the exporter `makeExporter()` returns.
    @Test("A collection with the word cloud on exports it in PDF, HTML and Word, through the sheet's own options")
    func sheetAsksEveryDrawingFormatForTheCloud() async throws {
        let collection = Collection(name: "Parity Fixture")
        collection.includeWordCloud = true
        let docs = Self.fixtureDocuments()

        var drawn: [ExportFormat] = []
        for format in ExportFormat.allCases {
            let options = format.exportOptions(for: collection)
            #expect(options.includeWordCloud == format.drawsWordCloud,
                    "\(format.rawValue) is asked for the cloud exactly when it draws one")
            guard format.drawsWordCloud else { continue }
            let exporter = try #require(format.makeExporter(), "\(format.rawValue) has no exporter")
            let data = try Data(contentsOf: try await exporter.export(
                metadata: Self.metadata, documents: docs, options: options))
            let marker: [String]
            switch format {
            case .html: marker = ["data:image/png;base64,"]
            case .pdf: marker = ["/Subtype /Image", "/Subtype/Image"]
            case .docx: marker = ["word/media/"]
            default: marker = []
            }
            #expect(marker.contains { data.range(of: Data($0.utf8)) != nil },
                    "The \(format.rawValue) export carries no word cloud")
            drawn.append(format)
        }
        // Counted, so that a `drawsWordCloud` answering `false` everywhere fails here and does
        // not pass by exporting nothing.
        #expect(Set(drawn) == [.pdf, .html, .docx])

        // With the setting off, no format is asked.
        collection.includeWordCloud = false
        #expect(ExportFormat.allCases.allSatisfy { !$0.exportOptions(for: collection).includeWordCloud })
    }

    // ── 2c. The cloud's terms (L55): the same rows in every format that draws the cloud. ──

    /// L55 (the Collections design's A12; the third review's J22): the web page and Word print the terms the image
    /// places as a table under it, and the PDF the same rows as lines, as it prints a volume's tables. Each format's
    /// exporter draws the cloud itself, the web page's and Word's through the drawing the sheet hands them and the
    /// PDF's through its own call, so this holds the three to one count.
    @Test("The cloud's terms print in every format that draws it, the same rows in each (L55)")
    func wordCloudTermsInEveryFormat() async throws {
        let docs = Self.fixtureDocuments()
        let htmlExporter = try #require(ExportFormat.html.makeExporter())
        let html = try String(contentsOf: try await htmlExporter.export(
            metadata: Self.metadata, documents: docs, options: Self.options), encoding: .utf8)
        let docxExporter = try #require(ExportFormat.docx.makeExporter())
        let docx = String(decoding: try Data(contentsOf: try await docxExporter.export(
            metadata: Self.metadata, documents: docs, options: Self.options)), as: UTF8.self)
        let pdf = try Self.pdfFullText(try await PDFCollectionExporter().export(
            metadata: Self.metadata, documents: docs, options: Self.options))
        // The rows of the page's first table, the terms the image places: a term and its count.
        let rows = html.matches(of: /<tr><td>([^<]+)<\/td><td class="num">([^<]+)<\/td><\/tr>/)
            .map { (term: String($0.output.1), count: String($0.output.2)) }
        #expect(rows.count >= 3, "the page prints too few of the cloud's terms to compare: \(rows)")
        let cell = "</w:t></w:r></w:p></w:tc><w:tc><w:p><w:pPr><w:spacing w:after=\"0\"/><w:jc w:val=\"right\"/></w:pPr>"
            + "<w:r><w:t xml:space=\"preserve\">"
        for row in rows {
            #expect(docx.contains(">\(row.term)\(cell)\(row.count)</w:t>"), "Word does not print \(row.term), \(row.count)")
            #expect(pdf.contains("\(row.term) | \(row.count)"), "the PDF does not print \(row.term) | \(row.count)")
        }
        #expect(pdf.contains("Term | Occurrences") && pdf.contains("Distinctive terms"),
                "the PDF prints no header for the terms, or no distinctive terms")
    }

    /// The sheet builds no options of its own: it asks the format, at both of its export calls. Since L48 the rendered
    /// formats' call passes the device's paper, which the format hands only to the PDF and Word.
    @Test("The export sheet takes its options from the format")
    func exportSheetAsksTheFormat() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Collections/CollectionExportSheet.swift"), encoding: .utf8)
        #expect(!source.contains("CollectionExportOptions("),
                "The sheet builds export options itself; ExportFormat.exportOptions(for:) is where the word-cloud rule lives")
        #expect(source.contains("options: selectedFormat.exportOptions(for: collection, paperSize: paperSize)"))
        #expect(source.contains("options: ExportFormat.zoteroJSON.exportOptions(for: collection)"))
    }

    // ── 3. The label rule: `Source:` appears once, in every format and the preview. ──

    @Test("A stored note already leading with Source: is not double-labelled")
    func sourceLabelIsNeverDoubled() async throws {
        let docs = Self.fixtureDocuments()
        let html = try String(contentsOf: try await HTMLCollectionExporter().export(
            metadata: Self.metadata, documents: docs, options: Self.options), encoding: .utf8)
        // The HTML label carries markup, so the doubled form is `Source:</strong> Source:` —
        // the exact shape that hid this from #960's first scan.
        #expect(!html.contains("Source:</strong> Source:"), """
            The preview double-labels post-1969 source notes (the stored note already \
            leads with `Source:` and the renderer prepends its own).
            """)
        let docxData = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: Self.metadata, documents: docs, options: Self.options))
        #expect(docxData.range(of: Data("Source: Source:".utf8)) == nil, "DOCX double-labels")
        let pdfText = try Self.pdfFullText(try await PDFCollectionExporter().export(
            metadata: Self.metadata, documents: docs, options: Self.options))
        #expect(!pdfText.contains("Source: Source:"), "PDF double-labels")
    }

    // ── 4. PDF: no page may be blank. ──

    @Test("No PDF page is empty of both text and images")
    func noBlankPDFPages() async throws {
        let docs = Self.fixtureDocuments()
        let url = try await PDFCollectionExporter().export(
            metadata: Self.metadata, documents: docs, options: Self.options)
        let pdf = try #require(PDFDocument(url: url))
        #expect(pdf.pageCount >= 3, "the fixture should paginate; got \(pdf.pageCount) pages")
        for i in 0..<pdf.pageCount {
            let text = (pdf.page(at: i)?.string ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            // A page whose only text is its folio is the #960 blank page. The word-cloud
            // page is exempt: its content is an image (folio-only text is correct there),
            // and it is page 2 by construction.
            if i == 1 { continue }
            #expect(text.count > 4, """
                Page \(i + 1) is blank except its folio. The known mechanism: an overflow \
                opens a fresh page and a whitespace-only remainder draws nothing on it \
                (trailing newlines in the composed body).
                """)
        }
    }

    // ── 5. DOCX: the TOC field ships with populated cached content. ──

    @Test("The DOCX TOC shows the contents without requiring a refresh")
    func docxTOCIsPopulated() async throws {
        let docs = Self.fixtureDocuments()
        let docxData = try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: Self.metadata, documents: docs, options: Self.options))
        #expect(docxData.range(of: Data("Right-click to update".utf8)) == nil, """
            The TOC field's cached content is a placeholder sentence, so every viewer \
            that does not auto-refresh fields (Pages, Quick Look, Word before update) \
            shows an empty contents where the preview shows the citation list. The field \
            may stay (Word still refreshes page numbers); its cached content should be \
            the real entries.
            """)
        #expect(docxData.range(of: Data("Document 931".utf8)) != nil)
    }

    // ── 6. "See also:" — real citations joined once, in every format (#1392). ──

    /// The related-documents line joins citations with "; ", and every citation the formatter
    /// returns ends in a period, so until #1392 all three formats printed "…, Document 3.; …".
    /// The contract fixture passes one hand-written citation with no period and could not see
    /// it.
    ///
    /// This drives the REAL resolver instead of formatting citations in the test: the last
    /// document in a collection cross-references the two before it (one in its own volume, one
    /// in another), and `CollectionContentResolver` turns those edges into the "See also:"
    /// citations from the bundled manifest, exactly as an export does. `frus1952-54v01p1`'s
    /// editor list prints "William F. Sanford, Jr., and" — which is why the assertions name the
    /// join and never refuse ".," outright. The citing document comes LAST so that in the PDF,
    /// whose text cannot be cut at a paragraph, the line runs to the end of the text.
    ///
    /// Since L49 the line names each document by its short form, which ends in its period as the full citation does,
    /// so the join is held as before.
    @Test("See also joins real citations with one period, in HTML, DOCX and PDF (#1392)")
    func seeAlsoJoinsRealCitationsOnce() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("seealso-1392-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("xref.sqlite")
        // The pipeline owns the schema and its migrations (`is_broken` among them).
        _ = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: dbURL), databaseURL: dbURL,
                                 volumesDirectory: volumes, concurrencyLimit: 1)
        try Self.insertCrossReferences(dbURL: dbURL, [
            (source: "d1", targetVolume: nil, target: "d3"),                  // same volume
            (source: "d1", targetVolume: "frus1952-54v02p1", target: "d7"),  // another volume
        ], sourceVolume: "frus1952-54v01p1")

        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let appState = AppState()
        appState.crossReferenceStore = try CrossReferenceStore(databaseURL: dbURL)
        let collection = Collection(name: "See also")
        context.insert(collection)
        var entries: [CollectionEntry] = []
        for (order, (volume, document)) in [("frus1952-54v01p1", "d3"),
                                            ("frus1952-54v02p1", "d7"),
                                            ("frus1952-54v01p1", "d1")].enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: document,
                                        volumeId: volume, sortOrder: order)
            entry.collection = collection
            context.insert(entry)
            entries.append(entry)
        }
        entries[2].includeRelatedDocuments = true
        try context.save()

        let items = try await CollectionContentResolver(appState: appState, modelContext: context)
            .resolve(collection: collection, entries: entries, allNotes: [], purpose: .preview)
        let citing = try #require(items.compactMap { item -> CollectionExportDocument? in
            if case .document(let doc) = item, doc.documentId == "d1" { return doc }
            return nil
        }.first)
        // The teeth: the related citations are the short forms (L49), each ending in its period. Were
        // they the `volumeId/documentId` fallback there would be nothing to double.
        let related = citing.relatedDocumentCitations
        try #require(related.count == 2, "expected two See-also citations, got \(related)")
        #expect(related == ["_FRUS_, 1952–1954, vol. I, pt. 1, doc. 3.", "_FRUS_, 1952–1954, vol. II, pt. 1, doc. 7."],
                "got \(related)")

        let html = try String(contentsOf: try await HTMLCollectionExporter().export(
            metadata: Self.metadata, items: items), encoding: .utf8)
        let docx = String(decoding: try Data(contentsOf: try await DocxCollectionExporter().export(
            metadata: Self.metadata, items: items)), as: UTF8.self)
        let pdf = try Self.pdfFullText(try await PDFCollectionExporter().export(
            metadata: Self.metadata, items: items))

        let htmlLine = try #require(Self.slice(html, from: "<p class=\"see-also\">", through: "</p>"),
                                    "the HTML has no See-also paragraph")
        // The DOCX line is one paragraph of runs; its text is what is left without the tags.
        let docxLine = try #require(Self.slice(docx, from: "See also:", through: "</w:p>"),
                                    "the DOCX has no See-also paragraph")
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        // PDF text breaks lines where the page does; a break is not a character of the line.
        let pdfLine = try #require(Self.slice(pdf, from: "See also:", through: nil),
                                   "the PDF has no See-also line")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        for (format, line) in [("HTML", htmlLine), ("DOCX", docxLine), ("PDF", pdfLine)] {
            #expect(line.contains("doc. 3; "), "\(format): the first citation must end at \"; \": \(line)")
            #expect(!line.contains(".;"), "\(format): a citation's period doubled before \"; \": \(line)")
            #expect(line.contains("doc. 7."), "\(format): the line must end in a period: \(line)")
            #expect(!line.contains("doc. 7.."), "\(format): the closing period doubled: \(line)")
        }
    }

    /// Inserts `cross_references` rows straight into the database, bypassing the pipeline's TEI
    /// walk — the resolver reads the table, not how it was filled.
    private static func insertCrossReferences(
        dbURL: URL,
        _ edges: [(source: String, targetVolume: String?, target: String)],
        sourceVolume: String
    ) throws {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK,
              let handle = db else {
            sqlite3_close(db)
            throw CrossReferenceError.databaseOpenFailed(message: "insertCrossReferences")
        }
        defer { sqlite3_close_v2(handle) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for edge in edges {
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(handle, """
                INSERT INTO cross_references
                (source_volume_id, source_document_id, target_volume_id, target_document_id,
                 reference_type, context)
                VALUES (?, ?, ?, ?, 'ref', NULL)
                """, -1, &stmt, nil) == SQLITE_OK else {
                throw CrossReferenceError.queryFailed(message: "prepare")
            }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, sourceVolume, -1, transient)
            sqlite3_bind_text(stmt, 2, edge.source, -1, transient)
            if let volume = edge.targetVolume {
                sqlite3_bind_text(stmt, 3, volume, -1, transient)
            } else {
                sqlite3_bind_null(stmt, 3)
            }
            sqlite3_bind_text(stmt, 4, edge.target, -1, transient)
            guard sqlite3_step(stmt) == SQLITE_DONE else {
                throw CrossReferenceError.queryFailed(message: "insert")
            }
        }
    }

    /// The text from `start` through the first `end` after it (inclusive), or through the end of
    /// `text` when `end` is nil; nil when either marker is missing.
    private static func slice(_ text: String, from start: String, through end: String?) -> String? {
        guard let lower = text.range(of: start) else { return nil }
        guard let end else { return String(text[lower.lowerBound...]) }
        guard let upper = text.range(of: end, range: lower.upperBound..<text.endIndex) else {
            return nil
        }
        return String(text[lower.lowerBound..<upper.upperBound])
    }

    // ── PDF text helper ──

    private static func pdfFullText(_ url: URL) throws -> String {
        let pdf = try #require(PDFDocument(url: url))
        return (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n")
    }

    // ── 4. One plan for three formats (L34): the same parts, in the same order, under the same numbers. ──

    /// The three exports of `items`, each as the text a reader meets: the page's text, the Word body's, and the
    /// PDF's pages joined.
    private static func texts(_ items: [CollectionExportItem], options: CollectionExportOptions,
                              name: String) async throws -> (html: String, word: String, pdf: String) {
        let metadata = CollectionExportMetadata(name: "\(name) \(UUID().uuidString)", note: nil)
        let htmlURL = try await HTMLCollectionExporter().export(metadata: metadata, items: items, options: options)
        let docxURL = try await DocxCollectionExporter().export(metadata: metadata, items: items, options: options)
        let pdfURL = try await PDFCollectionExporter().export(metadata: metadata, items: items, options: options)
        defer { [htmlURL, docxURL, pdfURL].forEach { try? FileManager.default.removeItem(at: $0) } }
        let page = try String(contentsOf: htmlURL, encoding: .utf8)
        let body = page.components(separatedBy: "<body>").last ?? page
        let html = body.replacing(/<[^>]+>/, with: " ").replacing(/\s+/, with: " ")
        let package = String(decoding: try Data(contentsOf: docxURL), as: UTF8.self)
        let wordBody = package.components(separatedBy: "<w:body>").last?.components(separatedBy: "</w:body>").first ?? ""
        let word = wordBody.matches(of: /<w:t(?: xml:space="preserve")?>([^<]*)<\/w:t>/).map { String($0.output.1) }.joined()
        return (html, word, try pdfFullText(pdfURL))
    }

    /// Whether each of `probes` is in `text`, in order.
    private static func inOrder(_ probes: [String], in text: String) -> Bool {
        var from = text.startIndex
        for probe in probes {
            guard let found = text.range(of: probe, range: from..<text.endIndex) else { return false }
            from = found.upperBound
        }
        return true
    }

    @Test("The three formats print a document's parts in the plan's order, the source note after the text (L34)")
    func partsInThePlansOrder() async throws {
        let doc = CollectionExportDocument(
            documentId: "d1", volumeId: "frus1952-54v03", sortOrder: 0, title: "Memorandum",
            bodyText: "The body of the memorandum.",
            noteTexts: ["A research note of the reader's."],
            citation: "Foreign Relations of the United States, Volume III, Document 931.",
            historyStateGovURL: "https://history.state.gov/historicaldocuments/frus1952-54v03/d931",
            sourceNoteText: "ODA files, lot 62 D 225",
            includeHeadnote: true, headnoteText: "The headnote's abstract.",
            relatedDocumentCitations: ["Foreign Relations of the United States, Volume III, Document 932."])
        var options = Self.options
        options.includeWordCloud = false
        let texts = try await Self.texts([.document(doc)], options: options, name: "Order")
        let order = ["Document 931", "The headnote's abstract.", "The body of the memorandum.",
                     "ODA files, lot 62 D 225", "Document 932", "A research note of the reader's."]
        for (format, text) in [("HTML", texts.html), ("Word", texts.word), ("PDF", texts.pdf)] {
            #expect(Self.inOrder(order, in: text), "\(format) prints the parts out of the plan's order")
        }
    }

    @Test("A source note longer than a line and a research note longer than a page print whole in the PDF (L34)")
    func longNotesPrintWhole() async throws {
        let source = (1...30).map { "Box \($0) of the lot file," }.joined(separator: " ") + " END-OF-SOURCE."
        let research = (1...400).map { "Line \($0) of a long note." }.joined(separator: " ") + " END-OF-NOTE."
        let doc = CollectionExportDocument(
            documentId: "d1", volumeId: "frus1952-54v03", sortOrder: 0, title: "Memorandum",
            bodyText: "A short body.", noteTexts: [research],
            citation: "Foreign Relations of the United States, Volume III, Document 931.", sourceNoteText: source)
        var options = Self.options
        options.includeWordCloud = false
        let pdf = try await Self.texts([.document(doc)], options: options, name: "Long").pdf
        // PDFKit joins a wrapped line's words with a line break; the probes are each on one line.
        #expect(pdf.contains("END-OF-SOURCE."), "the source note is cut at its first line")
        #expect(pdf.contains("Line 400 of a long note.") && pdf.contains("END-OF-NOTE."), "the research note is cut at a page")
        #expect(Self.inOrder(["A short body.", "Box 1 of the lot file", "Line 1 of a long note."], in: pdf),
                "the source note does not follow the text, or the note does not flow under it")
    }

    @Test("A contents list longer than a page prints every row in the PDF, each document under the same number in all three (#1984, #1993)")
    func longContentsAndRowNumbers() async throws {
        var items: [CollectionExportItem] = [.heading("Part One", level: 1)]
        for n in 1...60 {
            items.append(.document(CollectionExportDocument(
                documentId: "d\(n)", volumeId: "frus1946v06", sortOrder: n, title: "Telegram \(n)", bodyText: "Body \(n).",
                citation: "Foreign Relations of the United States, 1946, Volume VI, Document \(n + 400).")))
            if n == 30 { items.append(.heading("Part Two", level: 1)) }
        }
        items.append(.generated(CollectionGeneratedBlock(type: .bibliography, title: "Bibliography", rows: [])))
        var options = Self.options
        options.includeWordCloud = false
        options.includeSourceNote = false
        let texts = try await Self.texts(items, options: options, name: "Contents")
        // The PDF's contents run on past the first page: the last document's row is printed before its text.
        let lastRow = try #require(texts.pdf.range(of: "60. Foreign Relations of the United States, 1946"),
                                   "the PDF's contents list stops before its last row")
        let firstBody = try #require(texts.pdf.range(of: "Body 1."))
        #expect(lastRow.lowerBound < firstBody.lowerBound)
        // The documents alone are numbered, and the 31st, after a second section, is 31 in each format.
        #expect(texts.pdf.contains("31. Foreign Relations of the United States, 1946, Volume VI, Document 431."))
        #expect(texts.word.contains("31. Foreign Relations of the United States, 1946, Volume VI, Document 431."))
        #expect(texts.html.contains("31. Foreign Relations of the United States, 1946, Volume VI, Document 431."),
                "the web page's row for the 31st document is not numbered 31")
        #expect(!texts.html.contains("61. ") && !texts.html.contains("62. "), "the web page numbers a section or a block")
    }

    @Test("A summary prints under its label in all three formats, the plan's line (L34: 1.0's PDF printed none)")
    func summaryLabelInEveryFormat() async throws {
        let doc = CollectionExportDocument(
            documentId: "d1", volumeId: "frus1946v06", sortOrder: 0, bodyDepth: .summaryOnly, title: "Telegram 1",
            bodyText: "", citation: "Foreign Relations of the United States, 1946, Volume VI, Document 401.",
            summaryText: "Kennan reports the Soviet view.")
        var options = Self.options
        options.includeWordCloud = false
        let texts = try await Self.texts([.document(doc)], options: options, name: "Labels")
        for (format, text) in [("PDF", texts.pdf), ("Word file", texts.word), ("web page", texts.html)] {
            let label = try #require(text.range(of: "Summary"), "the \(format) prints no Summary label")
            let summary = try #require(text.range(of: "Kennan reports the Soviet view."), "the \(format) prints no summary")
            #expect(label.upperBound <= summary.lowerBound, "the \(format)'s label is not above its summary")
        }
    }

    // ── 5. The editors' marks of omission (L70): the sign and the mark under it, the same lines in every format. ──

    /// The paragraphs of the three exports of `items`, each read as words: the web page's `<p>`s, the Word body's
    /// `<w:p>`s and the PDF's lines, their tags out and their white space read as one space.
    private static func paragraphs(_ items: [CollectionExportItem], options: CollectionExportOptions) async throws
        -> [(format: String, lines: [String])] {
        let metadata = CollectionExportMetadata(name: "Marks \(UUID().uuidString)", note: nil)
        let htmlURL = try await HTMLCollectionExporter().export(metadata: metadata, items: items, options: options)
        let docxURL = try await DocxCollectionExporter().export(metadata: metadata, items: items, options: options)
        let pdfURL = try await PDFCollectionExporter().export(metadata: metadata, items: items, options: options)
        defer { [htmlURL, docxURL, pdfURL].forEach { try? FileManager.default.removeItem(at: $0) } }
        func words(_ text: String) -> String {
            text.replacing(/<[^>]+>/, with: " ").replacing(/\s+/, with: " ").trimmingCharacters(in: .whitespaces)
        }
        let page = try String(contentsOf: htmlURL, encoding: .utf8)
        let html = page.matches(of: /<p[ >][\s\S]*?<\/p>/).map { words(String($0.output)) }
        let package = String(decoding: try Data(contentsOf: docxURL), as: UTF8.self)
        let word = package.matches(of: /<w:p[ >][\s\S]*?<\/w:p>/).map { paragraph in
            words(String(paragraph.output).matches(of: /<w:t(?: xml:space="preserve")?>([^<]*)<\/w:t>/)
                .map { String($0.output.1) }.joined())
        }
        let pdf = try pdfFullText(pdfURL).components(separatedBy: .newlines).map(words)
        return [("web page", html), ("Word file", word), ("PDF", pdf)].map { ($0.0, $0.1.filter { !$0.isEmpty }) }
    }

    /// The selected passages depth keeps under *Left out of this collection.* an editors' mark of omission the words it
    /// leaves out held, and prints a mark left out alone where the volume prints it (L70; decision 303). The web page and
    /// Word are the kit's and the PDF the app's, each drawing the cut through its one path for a document's text, so the
    /// three are held to the same lines from one fixture: the despatch shaped as `frus1861` d275, its passages the first
    /// paragraph, the third and the fourth.
    @Test("The sign, the editors' mark under it and a mark printed in its place are the same lines in all three formats (L70)")
    func omissionMarksInEveryFormat() async throws {
        typealias F = OmissionMarkFixtures
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("frus1861", "d275", in: store)
            store.highlightRecords = try [F.law, F.friendship, F.riksdag].map {
                try F.highlight($0, in: model, volume: "frus1861")
            }
            let collection = F.collection("frus1861", "d275")
            let items = try await CollectionContentAssembly(collection: collection, notes: [], source: store,
                                                            locale: Locale(identifier: "en_US"))
                .resolve(entries: collection.entries.map { CollectionContentAssembly.Entry($0, proseParagraphs: nil) },
                         introduction: nil, purpose: .export)
            let sign = CollectionSelectedPassages.omissionSign
            for (format, lines) in try await Self.paragraphs(items, options: CollectionExportOptions(composing: collection)) {
                // Under each sign, the mark its words held: before the first passage the despatch's number and a row,
                // between the first and the second a paragraph and a row, after the last a row at a sentence's end.
                let underSigns = lines.indices.filter { lines[$0] == sign }
                    .map { $0 + 1 < lines.count ? lines[$0 + 1] : "" }
                #expect(underSigns == [F.row, F.row, F.inlineRow], "the \(format)'s signs: \(underSigns)")
                // Between the second passage and the third the volume prints a row and nothing else: the row, alone.
                #expect(lines.indices.contains { i in
                    lines[i] == F.row && i > 0 && lines[i - 1].hasSuffix("unbroken.")
                        && i + 1 < lines.count && lines[i + 1].hasPrefix("The Riksdag")
                }, "the \(format) does not print the row between the second passage and the third: \(lines)")
                #expect(!lines.joined(separator: " ").contains(F.audience), "the \(format) prints the text left out")
            }
        }
    }
}

// MARK: - WordCloudTableGapTests (L55)

/// L55, shown first (decision 183): a collection's word cloud is counted, drawn and handed to the exporters as a
/// picture, and its terms are dropped (the Collections design's A12; the third review's J22).
///
/// Written against the code before L55 and run on it: each test exports two collections whose documents use
/// different words, through the drawing the app's export sheet hands the exporters (`ExportFormat.makeExporter()`)
/// and the PDF's own, and reads what each format prints beside the image. Before L55 the web page and the Word file
/// give the image one sentence of alternative text, the same for every collection, and no format prints a term of
/// the cloud as text.
///
/// Version history:
///   1.0 — L55: initial implementation
@Suite("L55, shown first: a collection's word cloud prints its terms as text")
@MainActor
struct WordCloudTableGapTests {

    /// A document whose text repeats each word its count of times, one sentence a time.
    private static func document(_ id: String, _ words: [(String, Int)]) -> CollectionExportDocument {
        let body = words.flatMap { word, count in Array(repeating: "The \(word) was raised.", count: count) }
            .joined(separator: " ")
        return CollectionExportDocument(
            documentId: id, volumeId: "frus1961-63v11", sortOrder: 0, title: "Telegram \(id)", bodyText: body,
            citation: "Foreign Relations of the United States, 1961–1963, Volume XI, Document \(id.dropFirst()).")
    }

    /// The crisis's words: *quarantine* nine times, *blockade* six, *missile* four.
    private static let crisis = [document("d1", [("quarantine", 9), ("blockade", 6), ("missile", 4)])]
    /// Another collection's words: *salmon* nine times, *fishery* six, *treaty* four.
    private static let fisheries = [document("d2", [("salmon", 9), ("fishery", 6), ("treaty", 4)])]

    private static var options: CollectionExportOptions {
        var options = CollectionExportOptions()
        options.includeWordCloud = true
        return options
    }

    /// What one format wrote for `documents`, as text.
    private static func export(_ format: ExportFormat, _ documents: [CollectionExportDocument]) async throws -> String {
        let exporter = try #require(format.makeExporter(), "\(format.rawValue) has no exporter")
        let url = try await exporter.export(metadata: CollectionExportMetadata(name: "Gap \(UUID().uuidString)", note: nil),
                                            documents: documents, options: options)
        defer { try? FileManager.default.removeItem(at: url) }
        return String(decoding: try Data(contentsOf: url), as: UTF8.self)
    }

    /// The web page from its word cloud's figure to its contents list.
    private static func cloudSection(ofPage page: String) throws -> String {
        let start = try #require(page.range(of: "<figure class=\"word-cloud\">"), "the page has no word cloud")
        let end = try #require(page.range(of: "<nav>", range: start.upperBound..<page.endIndex))
        return String(page[start.lowerBound..<end.lowerBound])
    }

    /// The text of an attribute's first value after `marker`.
    private static func attribute(_ name: String, after marker: String, in text: String) throws -> String {
        let from = try #require(text.range(of: marker), "no \(marker)")
        let open = try #require(text.range(of: "\(name)=\"", range: from.lowerBound..<text.endIndex))
        let close = try #require(text.range(of: "\"", range: open.upperBound..<text.endIndex))
        return String(text[open.upperBound..<close.lowerBound])
    }

    @Test("The web page lists the cloud's terms in a table under the image, and its alternative text is the collection's own")
    func webPage() async throws {
        let crisis = try await Self.export(.html, Self.crisis)
        let fisheries = try await Self.export(.html, Self.fisheries)
        let section = try Self.cloudSection(ofPage: crisis)
        #expect(section.contains("<table"), "nothing under the image is a table")
        #expect(section.contains("<th scope=\"col\">"), "the table has no header for its columns")
        #expect(section.contains(">quarantine</td>") && section.contains(">blockade</td>"),
                "the cloud's terms are not in the table's cells")
        let crisisText = try Self.attribute("alt", after: "<figure class=\"word-cloud\">", in: crisis)
        let fisheriesText = try Self.attribute("alt", after: "<figure class=\"word-cloud\">", in: fisheries)
        #expect(crisisText != fisheriesText, "the image's alternative text is the same for both collections: \(crisisText)")
    }

    @Test("The Word file lists the cloud's terms in a table with a header row, and describes the image as the collection's own")
    func wordFile() async throws {
        let crisis = try await Self.export(.docx, Self.crisis)
        let fisheries = try await Self.export(.docx, Self.fisheries)
        let drawing = try #require(crisis.range(of: "name=\"Word cloud\""), "the Word file has no word cloud")
        let pageBreak = try #require(crisis.range(of: "<w:br w:type=\"page\"/>", range: drawing.upperBound..<crisis.endIndex))
        let after = String(crisis[drawing.upperBound..<pageBreak.lowerBound])
        #expect(after.contains("<w:tbl>"), "nothing under the image is a table")
        #expect(after.contains("<w:tblHeader/>"), "the table has no header row")
        #expect(after.contains(">quarantine</w:t>") && after.contains(">blockade</w:t>"),
                "the cloud's terms are not in the table's cells")
        let crisisText = try Self.attribute("descr", after: "<wp:docPr id=\"1001\"", in: crisis)
        let fisheriesText = try Self.attribute("descr", after: "<wp:docPr id=\"1001\"", in: fisheries)
        #expect(crisisText != fisheriesText, "the image's description is the same for both collections: \(crisisText)")
    }

    @Test("The PDF prints the cloud's terms with their counts, as it prints a volume's tables")
    func pdf() async throws {
        let url = try await PDFCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Gap \(UUID().uuidString)", note: nil),
            documents: Self.crisis, options: Self.options)
        defer { try? FileManager.default.removeItem(at: url) }
        let pdf = try #require(PDFDocument(url: url))
        let text = (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n")
        #expect(text.contains("Term | Occurrences"), "the PDF prints no header for the terms")
        #expect(text.contains("quarantine | 9") && text.contains("blockade | 6"), "the PDF prints no term with its count")
    }
}

// MARK: - WordCloudEightTelegramsTests (L55)

/// The third review's measurement for L55 (J22): the app's own count of the eight telegrams' terms, after stopwords and
/// lemmas, and what the export's tables print of it. The eight are `frus1946v06` d470, d473 to d477, d480 and d486,
/// Wave 6 prep's collection, read from the corpus mirror (`FRUS_TEI_MIRROR`, as `RealTEICoverageTests` reads it) and
/// counted from each document's body text as an export reads it; skipped where the mirror is not set.
///
/// It prints its figures, for the plan's record, and holds what does not depend on the device's settings: the table
/// lists the terms the image places, at most 140 of the many more the count kept.
///
/// Version history:
///   1.0 — L55: initial implementation
@Suite("L55: the eight telegrams' word cloud, counted by the app")
@MainActor
struct WordCloudEightTelegramsTests {

    static let documents = ["d470", "d473", "d474", "d475", "d476", "d477", "d480", "d486"]

    @Test("The eight telegrams' table lists the terms the image places, at most 140 of those counted",
          .enabled(if: RealTEICorpus.hasVolumes(["frus1946v06"])))
    func eightTelegrams() async throws {
        let url = try #require(RealTEICorpus.volumesDirectory).appendingPathComponent("frus1946v06.xml")
        var texts: [String] = []
        for id in Self.documents {
            let ast = try #require(try await FRUSDocumentParser().parseDocument(documentId: id, volumeURL: url), "no \(id)")
            texts.append(IndexingPipeline.extractBodyText(from: ast.nodes))
        }
        let drawn = try #require(await WordCloudExporter.collectionCloudImage(texts: texts, title: "Eight telegrams"))
        let cloud = drawn.cloud
        let counting = try #require(cloud.counting)
        let tables = cloud.tables(locale: Locale(identifier: "en_US"))
        print("[L55] eight telegrams: \(texts.map(\.count).reduce(0, +)) characters; \(counting.termCount) terms counted, "
              + "\(cloud.terms.count) placed; dictionary forms \(counting.dictionaryForms)")
        print("[L55] most frequent: " + cloud.terms.prefix(15).map { "\($0.term) \($0.count)" }.joined(separator: ", "))
        if case .ranked(let ranking)? = cloud.distinctive {
            print("[L55] distinctive: \(ranking.overRepresentedCount) over-represented of \(ranking.candidateCount) ranked "
                  + "(at least \(ranking.minimumCount)); first: "
                  + ranking.rows.prefix(15).map { "\($0.term) \(String(format: "%.1f", $0.keyness))" }.joined(separator: ", "))
        } else {
            print("[L55] distinctive: \(String(describing: cloud.distinctive))")
        }
        for line in tables.flatMap(\.notes) { print("[L55] note: \(line)") }
        #expect(!cloud.terms.isEmpty && cloud.terms.count <= 140 && cloud.terms.count <= counting.termCount)
        #expect(tables.first?.rows.compactMap(\.first) == cloud.terms.map(\.term))
        #expect(counting.documentCount == 8)
    }
}

// MARK: - TaggedPDFReading (L60)

/// A PDF's tags, title and links as Core Graphics' own parser reads them (`CGPDFDocument`), for the suites that read the
/// collection PDF's structure (L60): whether the catalog marks the file as tagged, the information dictionary's title,
/// and the structure tree from `/StructTreeRoot` down, each element with its type, its attributes, the page it names and
/// its kids in order: the elements under it, the marked content it holds by page and number, and the annotations it
/// holds by object reference.
///
/// Version history:
///   1.0 — L60: initial implementation
struct TaggedPDFReading {

    /// One element of the structure tree.
    final class Element {
        /// The element's structure type, its `/S`: `Document`, `H2`, `P`, `TD`, `Link`.
        let type: String
        /// Its `/Alt`, the standard's key for alternative text.
        let alternativeText: String?
        /// Its `/T`.
        let title: String?
        /// Its `/Lang`.
        let language: String?
        /// The zero-based index of the page its `/Pg` names, or `nil` for none.
        let page: Int?
        /// What it holds, in order.
        fileprivate(set) var kids: [Kid] = []

        init(type: String, alternativeText: String?, title: String?, language: String?, page: Int?) {
            self.type = type
            self.alternativeText = alternativeText
            self.title = title
            self.language = language
            self.page = page
        }

        /// The elements directly under this one, in order.
        var elements: [Element] { kids.compactMap { if case .element(let element) = $0 { element } else { nil } } }
        /// This element and every element under it, in the tree's order.
        var all: [Element] { [self] + elements.flatMap(\.all) }
        /// The annotations it holds by object reference, by subtype.
        var annotations: [String] { kids.compactMap { if case .annotation(_, let subtype, _) = $0 { subtype } else { nil } } }
        /// Where the annotations it holds lead: a URI, `#` and a destination's name, or `#page` and the zero-based index of
        /// the page an explicit destination names.
        var targets: [String] { kids.compactMap { if case .annotation(_, _, let target) = $0 { target } else { nil } } }
        /// The marked content it holds, as page and number.
        var content: [(page: Int?, mcid: Int)] {
            kids.compactMap { if case .content(let page, let mcid) = $0 { (page, mcid) } else { nil } }
        }
    }

    /// One kid of an element.
    enum Kid {
        /// An element under it.
        case element(Element)
        /// A marked-content sequence it holds: an MCID on a page.
        case content(page: Int?, mcid: Int)
        /// An annotation it holds by object reference, with the annotation's subtype and where it leads: a URI, `#` and a
        /// destination's name, or `#page` and the index of the page an explicit destination names.
        case annotation(page: Int?, subtype: String, target: String?)
    }

    /// What one page's content stream draws, by where it is drawn: inside a marked-content sequence of the tree (by its
    /// number), inside an artifact, or outside both.
    struct PageText {
        /// The text of each marked-content sequence of the tree, by its MCID.
        var marked: [Int: String] = [:]
        /// Every marked-content sequence of the tree the page opens, by its MCID, with text or not: an image's has none.
        var sequences: Set<Int> = []
        /// The text drawn inside artifacts, in order.
        var artifacts = ""
        /// The text drawn outside any marked-content sequence.
        var unmarked = ""
    }

    /// Whether the catalog's `/MarkInfo` marks the file as tagged.
    let isMarked: Bool
    /// The information dictionary's `/Title`.
    let title: String?
    /// The structure tree's top elements, the kids of `/StructTreeRoot`; empty when the file has no tree.
    let roots: [Element]
    /// What each page draws, by page index.
    let pages: [PageText]

    /// The tree's first top element, the document's: `nil` when the file has no tree.
    var structureTree: Element? { roots.first }

    /// The words of `element` and the elements under it, in the tree's order: its marked content's text, read from the
    /// pages it names.
    func text(of element: Element) -> String {
        element.kids.map { kid -> String in
            switch kid {
            case .element(let child): text(of: child)
            case .content(let page, let mcid): page.flatMap { pages.indices.contains($0) ? pages[$0].marked[mcid] : nil } ?? ""
            case .annotation: ""
            }
        }.joined()
    }

    /// Reads the PDF whose file is `data`, or `nil` when it does not open.
    init?(data: Data) {
        guard let provider = CGDataProvider(data: data as CFData), let document = CGPDFDocument(provider),
              let catalog = document.catalog else { return nil }
        pages = (0..<document.numberOfPages).map { index in
            document.page(at: index + 1).map(ContentScan.text(of:)) ?? PageText()
        }
        var pageNumbers: [Int: Int] = [:]
        for number in 0..<document.numberOfPages {
            if let dictionary = document.page(at: number + 1)?.dictionary { pageNumbers[unsafeBitCast(dictionary, to: Int.self)] = number }
        }
        var marked = false
        if let markInfo = Self.dictionary(catalog, "MarkInfo") {
            var value: CGPDFBoolean = 0
            marked = CGPDFDictionaryGetBoolean(markInfo, "Marked", &value) && value != 0
        }
        isMarked = marked
        title = document.info.flatMap { Self.string($0, "Title") }

        func page(of dictionary: CGPDFDictionaryRef) -> Int? {
            Self.dictionary(dictionary, "Pg").flatMap { pageNumbers[unsafeBitCast($0, to: Int.self)] }
        }
        func kids(_ object: CGPDFObjectRef, page inherited: Int?, into element: Element) {
            switch CGPDFObjectGetType(object) {
            case .integer:
                var mcid: CGPDFInteger = 0
                if CGPDFObjectGetValue(object, .integer, &mcid) { element.kids.append(.content(page: inherited, mcid: Int(mcid))) }
            case .array:
                var array: CGPDFArrayRef?
                guard CGPDFObjectGetValue(object, .array, &array), let array else { return }
                for index in 0..<CGPDFArrayGetCount(array) {
                    var kid: CGPDFObjectRef?
                    if CGPDFArrayGetObject(array, index, &kid), let kid { kids(kid, page: inherited, into: element) }
                }
            case .dictionary:
                var dictionary: CGPDFDictionaryRef?
                guard CGPDFObjectGetValue(object, .dictionary, &dictionary), let dictionary else { return }
                let kidPage = page(of: dictionary) ?? inherited
                switch Self.name(dictionary, "Type") {
                case "MCR":
                    var mcid: CGPDFInteger = 0
                    if CGPDFDictionaryGetInteger(dictionary, "MCID", &mcid) {
                        element.kids.append(.content(page: kidPage, mcid: Int(mcid)))
                    }
                case "OBJR":
                    let annotation = Self.dictionary(dictionary, "Obj")
                    let subtype = annotation.flatMap { Self.name($0, "Subtype") } ?? "?"
                    let uri = annotation.flatMap { Self.dictionary($0, "A") }.flatMap { Self.string($0, "URI") }
                    // A destination by name, or, as Core Graphics writes a named one, an array whose first element is the page.
                    var destination = annotation.flatMap { Self.string($0, "Dest") ?? Self.name($0, "Dest") }.map { "#" + $0 }
                    var array: CGPDFArrayRef?
                    var target: CGPDFDictionaryRef?
                    if destination == nil, let annotation, CGPDFDictionaryGetArray(annotation, "Dest", &array), let array,
                       CGPDFArrayGetDictionary(array, 0, &target), let target {
                        destination = pageNumbers[unsafeBitCast(target, to: Int.self)].map { "#page \($0)" }
                    }
                    element.kids.append(.annotation(page: kidPage, subtype: subtype, target: uri ?? destination))
                default:
                    if let child = read(dictionary, page: kidPage) { element.kids.append(.element(child)) }
                }
            default:
                break
            }
        }
        func read(_ dictionary: CGPDFDictionaryRef, page: Int?) -> Element? {
            guard let type = Self.name(dictionary, "S") else { return nil }
            let element = Element(type: type, alternativeText: Self.string(dictionary, "Alt"),
                                  title: Self.string(dictionary, "T"), language: Self.string(dictionary, "Lang"),
                                  page: page)
            var kid: CGPDFObjectRef?
            if CGPDFDictionaryGetObject(dictionary, "K", &kid), let kid { kids(kid, page: page, into: element) }
            return element
        }
        var top: [Element] = []
        if let root = Self.dictionary(catalog, "StructTreeRoot") {
            let holder = Element(type: "StructTreeRoot", alternativeText: nil, title: nil, language: nil, page: nil)
            var kid: CGPDFObjectRef?
            if CGPDFDictionaryGetObject(root, "K", &kid), let kid { kids(kid, page: nil, into: holder) }
            top = holder.elements
        }
        roots = top
    }

    /// Reads a page's content stream with Core Graphics' scanner: each text operator's string, decoded by its font's
    /// `/ToUnicode` map where it has one and as Mac Roman otherwise, put with the marked-content sequence it is drawn in.
    final class ContentScan {
        /// What the page draws, so far.
        var text = PageText()
        /// The sequences open, innermost last: each one's MCID, `artifact`, or `nil` for one whose text is the enclosing
        /// one's; and whether it replaces what it draws with its `/ActualText`, as Core Graphics writes a ligature.
        private var open: [(target: Int?, replaced: Bool)] = []
        private static let artifact = -1
        private let stream: CGPDFContentStreamRef
        private var decode: (Data) -> String = { String(data: $0, encoding: .macOSRoman) ?? "" }
        private var fonts: [String: (Data) -> String] = [:]

        private init(stream: CGPDFContentStreamRef) { self.stream = stream }

        /// What `page` draws.
        static func text(of page: CGPDFPage) -> PageText {
            let stream = CGPDFContentStreamCreateWithPage(page)
            defer { CGPDFContentStreamRelease(stream) }
            guard let table = CGPDFOperatorTableCreate() else { return PageText() }
            defer { CGPDFOperatorTableRelease(table) }
            CGPDFOperatorTableSetCallback(table, "BDC") { scanner, info in
                let scan = Unmanaged<ContentScan>.fromOpaque(info!).takeUnretainedValue()
                var properties: CGPDFDictionaryRef?
                var mcid: CGPDFInteger = 0
                var hasMCID = false
                var actualText: String?
                if CGPDFScannerPopDictionary(scanner, &properties), let properties {
                    hasMCID = CGPDFDictionaryGetInteger(properties, "MCID", &mcid)
                    var string: CGPDFStringRef?
                    if CGPDFDictionaryGetString(properties, "ActualText", &string), let string, let text = CGPDFStringCopyTextString(string) {
                        actualText = text as String
                    }
                } else {
                    var name: UnsafePointer<CChar>?
                    _ = CGPDFScannerPopName(scanner, &name)
                }
                var tag: UnsafePointer<CChar>?
                let artifact = CGPDFScannerPopName(scanner, &tag) && tag.map { String(cString: $0) } == "Artifact"
                if let actualText { scan.append(actualText) }
            if hasMCID, !artifact { scan.text.sequences.insert(Int(mcid)) }
                scan.open.append((artifact ? ContentScan.artifact : hasMCID ? Int(mcid) : nil, actualText != nil))
            }
            CGPDFOperatorTableSetCallback(table, "BMC") { scanner, info in
                var tag: UnsafePointer<CChar>?
                let artifact = CGPDFScannerPopName(scanner, &tag) && tag.map { String(cString: $0) } == "Artifact"
                Unmanaged<ContentScan>.fromOpaque(info!).takeUnretainedValue().open.append((artifact ? ContentScan.artifact : nil, false))
            }
            CGPDFOperatorTableSetCallback(table, "EMC") { _, info in
                let scan = Unmanaged<ContentScan>.fromOpaque(info!).takeUnretainedValue()
                if !scan.open.isEmpty { scan.open.removeLast() }
            }
            CGPDFOperatorTableSetCallback(table, "Tf") { scanner, info in
                var size: CGPDFReal = 0
                _ = CGPDFScannerPopNumber(scanner, &size)
                var name: UnsafePointer<CChar>?
                if CGPDFScannerPopName(scanner, &name), let name {
                    Unmanaged<ContentScan>.fromOpaque(info!).takeUnretainedValue().selectFont(String(cString: name))
                }
            }
            let show: CGPDFOperatorCallback = { scanner, info in
                var string: CGPDFStringRef?
                if CGPDFScannerPopString(scanner, &string), let string {
                    Unmanaged<ContentScan>.fromOpaque(info!).takeUnretainedValue().add(string)
                }
            }
            CGPDFOperatorTableSetCallback(table, "Tj", show)
            CGPDFOperatorTableSetCallback(table, "'", show)
            CGPDFOperatorTableSetCallback(table, "\"", show)
            CGPDFOperatorTableSetCallback(table, "TJ") { scanner, info in
                var array: CGPDFArrayRef?
                guard CGPDFScannerPopArray(scanner, &array), let array else { return }
                let scan = Unmanaged<ContentScan>.fromOpaque(info!).takeUnretainedValue()
                for index in 0..<CGPDFArrayGetCount(array) {
                    var string: CGPDFStringRef?
                    if CGPDFArrayGetString(array, index, &string), let string { scan.add(string) }
                }
            }
            let scan = ContentScan(stream: stream)
            let scanner = CGPDFScannerCreate(stream, table, Unmanaged.passUnretained(scan).toOpaque())
            defer { CGPDFScannerRelease(scanner) }
            _ = CGPDFScannerScan(scanner)
            return scan.text
        }

        /// The decoder of the font the page names `name`.
        private func selectFont(_ name: String) {
            if let known = fonts[name] { decode = known; return }
            var decoder: (Data) -> String = { String(data: $0, encoding: .macOSRoman) ?? "" }
            if let object = CGPDFContentStreamGetResource(stream, "Font", name) {
                var font: CGPDFDictionaryRef?
                var map: CGPDFStreamRef?
                if CGPDFObjectGetValue(object, .dictionary, &font), let font, CGPDFDictionaryGetStream(font, "ToUnicode", &map), let map {
                    var format = CGPDFDataFormat.raw
                    if let data = CGPDFStreamCopyData(map, &format) as Data? { decoder = Self.decoder(cmap: String(decoding: data, as: UTF8.self)) }
                }
            }
            fonts[name] = decoder
            decode = decoder
        }

        /// Adds `string`'s text to the sequence open, unless an `/ActualText` stands for it.
        private func add(_ string: CGPDFStringRef) {
            guard let bytes = CGPDFStringGetBytePtr(string), !open.contains(where: \.replaced) else { return }
            append(decode(Data(bytes: bytes, count: CGPDFStringGetLength(string))))
        }

        /// Adds `decoded` to the innermost sequence that has a target: an MCID's, the artifacts', or, outside any, the
        /// page's unmarked text.
        private func append(_ decoded: String) {
            switch open.last(where: { $0.target != nil })?.target {
            case nil: text.unmarked += decoded
            case Self.artifact?: text.artifacts += decoded
            case let mcid?: text.marked[mcid, default: ""] += decoded
            }
        }

        /// A `/ToUnicode` map's decoder: its `bfchar` and `bfrange` entries, read as codes of the width its entries are
        /// written in.
        static func decoder(cmap: String) -> (Data) -> String {
            var map: [UInt32: String] = [:]
            var width = 1
            func hex(_ s: Substring) -> UInt32 { UInt32(s, radix: 16) ?? 0 }
            func unicode(_ s: Substring) -> String {
                var units: [UInt16] = []
                var index = s.startIndex
                while index < s.endIndex, let end = s.index(index, offsetBy: 4, limitedBy: s.endIndex) {
                    units.append(UInt16(s[index..<end], radix: 16) ?? 0)
                    index = end
                }
                return String(decoding: units, as: UTF16.self)
            }
            let tokens = try! NSRegularExpression(pattern: "<([0-9A-Fa-f]+)>")
            for section in ["bfchar", "bfrange"] {
                var rest = cmap[...]
                while let begin = rest.range(of: "begin" + section), let end = rest.range(of: "end" + section, range: begin.upperBound..<rest.endIndex) {
                    let body = String(rest[begin.upperBound..<end.lowerBound])
                    for line in body.split(whereSeparator: \.isNewline) {
                        let found = tokens.matches(in: String(line), range: NSRange(location: 0, length: (String(line) as NSString).length))
                            .map { Substring((String(line) as NSString).substring(with: $0.range(at: 1))) }
                        if section == "bfchar", found.count >= 2 {
                            width = max(1, found[0].count / 2)
                            map[hex(found[0])] = unicode(found[1])
                        } else if section == "bfrange", found.count >= 3 {
                            width = max(1, found[0].count / 2)
                            let first = hex(found[0]), last = hex(found[1])
                            let start = Array(unicode(found[2]).unicodeScalars)
                            guard let base = start.last?.value else { continue }
                            for code in first...max(first, last) {
                                let scalar = Unicode.Scalar(base + code - first).map(String.init) ?? ""
                                map[code] = String(String.UnicodeScalarView(start.dropLast())) + scalar
                            }
                        }
                    }
                    rest = rest[end.upperBound...]
                }
            }
            return { data in
                let bytes = [UInt8](data)
                var result = ""
                var index = 0
                while index + width <= bytes.count {
                    var code: UInt32 = 0
                    for offset in 0..<width { code = code << 8 | UInt32(bytes[index + offset]) }
                    result += map[code] ?? ""
                    index += width
                }
                return result
            }
        }
    }

    private static func dictionary(_ dictionary: CGPDFDictionaryRef, _ key: String) -> CGPDFDictionaryRef? {
        var value: CGPDFDictionaryRef?
        return CGPDFDictionaryGetDictionary(dictionary, key, &value) ? value : nil
    }

    private static func name(_ dictionary: CGPDFDictionaryRef, _ key: String) -> String? {
        var value: UnsafePointer<CChar>?
        guard CGPDFDictionaryGetName(dictionary, key, &value), let value else { return nil }
        return String(cString: value)
    }

    private static func string(_ dictionary: CGPDFDictionaryRef, _ key: String) -> String? {
        var value: CGPDFStringRef?
        guard CGPDFDictionaryGetString(dictionary, key, &value), let value, let text = CGPDFStringCopyTextString(value) else {
            return nil
        }
        return text as String
    }
}

// MARK: - TaggedPDFGapTests (L60)

/// L60, shown first (decision 183): the collection's PDF has no tags, no title and no links (the Collections design's
/// §3.8 and its candidate 12; the third review's J19).
///
/// Written against the code before L60 and run on it: each test exports the plain collection's two telegrams under a
/// name through the PDF exporter and reads the file back, its catalog, information dictionary and structure tree
/// through Core Graphics' own parser (`TaggedPDFReading`) and its annotations through PDFKit. Before L60 the catalog
/// marks nothing and holds no tree, so a screen reader finds no heading; the information dictionary names no title, so a
/// reader's window shows the file's name; and no page holds an annotation, so a contents row leads nowhere and a
/// document's address is text.
///
/// Version history:
///   1.0 — L60: initial implementation
@Suite("L60, shown first: the collection's PDF is tagged, titled and linked")
@MainActor
struct TaggedPDFGapTests {

    typealias F = CollectionRenderingFixtures

    /// The collection's name, which the PDF's title should be.
    private static let name = "The Crisis: A Reader"

    /// The plain collection's PDF under ``name``: its file's bytes, read back by PDFKit and by Core Graphics' parser.
    private static func export() async throws -> (pdf: PDFDocument, tags: TaggedPDFReading) {
        let (_, items, options) = try await F.plain()
        let url = try await PDFCollectionExporter().export(
            metadata: CollectionExportMetadata(name: name, note: nil, exportDate: F.exportDate), items: items, options: options)
        defer { try? FileManager.default.removeItem(at: url) }
        let data = try Data(contentsOf: url)
        return (try #require(PDFDocument(data: data)), try #require(TaggedPDFReading(data: data)))
    }

    @Test("The catalog marks the PDF as tagged and holds a structure tree, whose root is the document's, in English")
    func tagged() async throws {
        // The tags are written with the structure-tree API of iOS and macOS 27; before 27 the PDF has none.
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        let (_, tags) = try await Self.export()
        #expect(tags.isMarked, "the catalog does not mark the PDF as tagged")
        let root = try #require(tags.structureTree, "the PDF holds no structure tree")
        #expect(root.type == "Document" && root.language == "en",
                "the tree's root is \(root.type), in \(root.language ?? "no language")")
    }

    @Test("Its headings are tagged at the plan's levels: the collection's title, and each document's citation and heading")
    func headings() async throws {
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        let (_, tags) = try await Self.export()
        let root = try #require(tags.structureTree, "the PDF holds no structure tree, so a screen reader finds no heading")
        let headings = root.all.map(\.type).filter { $0.hasPrefix("H") && $0.count == 2 }
        // The cover's title is level 1 and its contents list's heading level 2, as the web page heads them; each
        // document's citation, which leads it, level 2; the volume's heading inside its text, level 3 (the plan's one
        // heading rule, J32).
        #expect(headings == ["H1", "H2", "H2", "H3", "H2", "H3"], "the tree's headings are \(headings)")
    }

    @Test("Its information dictionary names the collection as its title")
    func title() async throws {
        let (pdf, tags) = try await Self.export()
        #expect(tags.title == Self.name, "the PDF's title is \(tags.title.map { "\"\($0)\"" } ?? "not given")")
        #expect(pdf.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String == Self.name)
    }

    @Test("Each contents row links to its document's page, and the first document's address to history.state.gov")
    func links() async throws {
        let (pdf, _) = try await Self.export()
        let contents = try #require(pdf.page(at: 0))
        // A row that wraps holds an annotation for each of its lines, so the pages are read once each, in order.
        let targets = contents.annotations.compactMap { $0.destination?.page.map { pdf.index(for: $0) } }
            .reduce(into: [Int]()) { if $0.last != $1 { $0.append($1) } }
        #expect(targets == [1, 2], "the contents rows lead to pages \(targets), where the documents begin on pages 1 and 2")
        let address = "https://history.state.gov/historicaldocuments/frus1961-63v11/d7"
        let urls = Set((pdf.page(at: 1)?.annotations ?? []).compactMap { $0.url?.absoluteString })
        #expect(urls == [address], "the first document's page links to \(urls.sorted())")
    }

    @Test("Control: the PDF prints each contents row and each document's text, as before")
    func control() async throws {
        let (pdf, _) = try await Self.export()
        #expect(pdf.pageCount == 3, "cover, then a page for each of the two telegrams")
        let cover = pdf.page(at: 0)?.string ?? ""
        let telegram = pdf.page(at: 1)?.string ?? "", memorandum = pdf.page(at: 2)?.string ?? ""
        #expect(cover.contains(Self.name) && cover.contains("1. Telegram From the Embassy in France"), "\(cover)")
        #expect(telegram.contains("The Ambassador saw the Foreign Minister"))
        #expect(memorandum.contains("The Executive Committee met"))
    }
}

// MARK: - TaggedPDFTests (L60)

/// L60: the collection's PDF tagged as each row draws it, with its title and links (the Collections design's
/// candidate 12; the third review's J19).
///
/// Each test exports a collection through the PDF exporter and reads the file back: its structure tree, each page's
/// marked content and artifacts through Core Graphics' own parser (`TaggedPDFReading`), its annotations through PDFKit.
/// The everything collection holds every item kind the exporter draws: prose with a link, sections at three levels,
/// excerpts, a telegram with a list, a table, a figure and footnotes, a summary, a headnote of each writer, research
/// notes, two blocks, the method appendix and the colophon. The tags are written on iOS and macOS 27 alone; each test
/// that reads them returns before 27.
///
/// Version history:
///   1.0 — L60: initial implementation
@Suite("L60: the collection's PDF is tagged as each row draws it, with its title and links")
@MainActor
struct TaggedPDFTests {

    typealias F = CollectionRenderingFixtures

    /// The PDF of `items` under `options`, read back by PDFKit and by Core Graphics' parser, with its file's bytes.
    static func export(_ metadata: CollectionExportMetadata, _ items: [CollectionExportItem],
                       _ options: CollectionExportOptions, writesTags: Bool = true,
                       figures: FigureImageStore = FigureImageStore()) async throws
        -> (pdf: PDFDocument, tags: TaggedPDFReading, data: Data) {
        let exporter = PDFCollectionExporter()
        exporter.figureImages = figures
        exporter.writesTags = writesTags
        let url = try await exporter.export(metadata: metadata, items: items, options: options)
        defer { try? FileManager.default.removeItem(at: url) }
        let data = try Data(contentsOf: url)
        return (try #require(PDFDocument(data: data)), try #require(TaggedPDFReading(data: data)), data)
    }

    /// The everything collection's PDF, without its word cloud unless `wordCloud`, under its options as `change` leaves
    /// them.
    static func everything(wordCloud: Bool = false, writesTags: Bool = true,
                           _ change: (inout CollectionExportOptions) -> Void = { _ in }) async throws
        -> (pdf: PDFDocument, tags: TaggedPDFReading, data: Data) {
        let (metadata, items, base) = try await F.everything()
        var options = base
        options.includeWordCloud = wordCloud
        change(&options)
        return try await export(metadata, items, options, writesTags: writesTags)
    }

    /// `text` with its runs of white space one space each, and none at its ends: what a reader hears, wherever its
    /// lines broke.
    static func words(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// `text` without its white space, to compare words a line may break between: a page draws no space at a line's end.
    static func squashed(_ text: String) -> String { text.filter { !$0.isWhitespace } }

    /// The tree under `element` as indented lines, each element's type and the start of its words: a failure's
    /// message, and the log's record of what was read.
    static func outline(_ tags: TaggedPDFReading, _ element: TaggedPDFReading.Element, depth: Int = 0) -> [String] {
        let words = Self.words(tags.text(of: element))
        let annotations = element.annotations.isEmpty ? "" : " +\(element.annotations.count) annotation(s)"
        return ["\(String(repeating: "  ", count: depth))\(element.type) \"\(words.prefix(70))\"\(annotations)"]
            + element.elements.flatMap { outline(tags, $0, depth: depth + 1) }
    }

    /// The elements of `type` under `element`, in the tree's order.
    static func all(_ type: String, in element: TaggedPDFReading.Element) -> [TaggedPDFReading.Element] {
        element.all.filter { $0.type == type }
    }

    @Test("Every word each page prints is in the tree or an artifact; the artifacts' words are the folio, a table's bars and the notes' rule", arguments: [
        CollectionDocumentBreak?.none, .runOn,
    ])
    func everyWordIsTagged(documentBreak: CollectionDocumentBreak?) async throws {
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        let (pdf, tags, data) = try await Self.everything(wordCloud: true) { $0.documentBreak = documentBreak }
        // The file, for a session to read in PDFKit's accessibility tree on a Mac: the host's temporary folder.
        let saved = FileManager.default.temporaryDirectory
            .appendingPathComponent("L60-everything-\(documentBreak?.rawValue ?? "default").pdf")
        try data.write(to: saved)
        print("[L60] saved: \(saved.path)")
        let root = try #require(tags.structureTree)
        #expect(tags.pages.count == pdf.pageCount)
        var drawn = Set<String>()
        for (index, page) in tags.pages.enumerated() {
            #expect(Self.words(page.unmarked).isEmpty, "page \(index + 1) draws \(page.unmarked.debugDescription) outside the tree and its artifacts")
            let artifacts = page.artifacts.filter { !$0.isWhitespace && $0 != "|" }
            #expect(artifacts == "\(index + 1)", "page \(index + 1)'s artifacts are \(page.artifacts.debugDescription)")
            drawn.formUnion(page.sequences.map { "\(index):\($0)" })
        }
        // What the tree holds is what the pages draw, each sequence once: none drawn and left out, none named and not drawn.
        let named = root.all.flatMap(\.content).map { "\($0.page.map(String.init) ?? "?"):\($0.mcid)" }
        #expect(Set(named) == drawn, "the tree names \(Set(named).subtracting(drawn).sorted()) not drawn, and leaves out \(drawn.subtracting(named).sorted())")
        #expect(named.count == Set(named).count, "a sequence is named twice")
    }

    @Test("The tree's outline: the cover's title and front matter, its contents, then each item in order, each document and block a section")
    func outline() async throws {
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        let (metadata, items, _) = try await F.everything()
        let (_, tags, _) = try await Self.everything()
        let root = try #require(tags.structureTree)
        for line in Self.outline(tags, root) { print("[L60] \(line)") }
        #expect(root.type == "Document" && root.language == "en")
        let colophon = 1 + CollectionColophon.sourceLines(for: items, embedsWordCloud: false).count
        #expect(metadata.includeColophon)
        let expected = ["H1", "P", "P", "P", "P", "P", "H2", "TOC",
                        "P", "P", "H2", "Sect", "H3", "BlockQuote", "H4", "Sect", "Sect", "Sect", "Sect", "Sect",
                        "BlockQuote", "Sect", "Sect", "Sect"] + Array(repeating: "P", count: colophon)
        #expect(root.elements.map(\.type) == expected, "\(root.elements.map(\.type))")
        // The cover's words.
        let top = root.elements.map { Self.words(tags.text(of: $0)) }
        #expect(top.prefix(7).map(Self.squashed) == ["The Crisis: A Reader", "A documentary record", "Compiled by A. Researcher",
                                                     "Project: Crisis Diplomacy", "How did quarantine become the word?",
                                                     "Cables and memoranda of October 1962.", "Contents"].map(Self.squashed),
                "\(top.prefix(7))")
        // Each document's section opens with its heading at the plan's level: Part I's document at 3, Subsection i's at 5.
        let sections = root.elements.filter { $0.type == "Sect" }
        #expect(sections.map { $0.elements.first?.type ?? "" } == ["H3", "H5", "H5", "H5", "H5", "H5", "H2", "H2", "H2"],
                "\(sections.map { $0.elements.first?.type ?? "" })")
    }

    @Test("Headings: the title, the contents, the sections at their levels, each document's citation and the volume's heading under it, the blocks and the appendix")
    func headings() async throws {
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        let (_, tags, _) = try await Self.everything()
        let root = try #require(tags.structureTree)
        let headings = root.all.filter { $0.type.count == 2 && $0.type.hasPrefix("H") }
            .map { "\($0.type) \(Self.words(tags.text(of: $0)))" }
        for heading in headings { print("[L60] heading: \(heading)") }
        let expected = [
            "H1 The Crisis: A Reader", "H2 Contents", "H2 Part I: The Discovery",
            "H3 Foreign Relations of the United States, 1961–1963, Volume XI, Document 7.",
            "H4 7. Telegram From the Embassy in France to the Department of State",
            "H3 Section A", "H4 Subsection i",
            "H5 Foreign Relations of the United States, 1961–1963, Volume XI, Document 8.",
            "H5 Cuban Missile Crisis — d9",
            "H5 The Havana despatch",
            "H5 Foreign Relations of the United States, 1961–1963, Volume XI, Document 7, again.",
            "H6 7. Telegram From the Embassy in France to the Department of State",
            "H5 Foreign Relations of the United States, 1961–1963, Volume XI, Document 11.",
            "H2 Sources & Archives", "H2 Bibliography", "H2 Method",
        ]
        // The volume's heading carries its source note's call: its words are the heading's, a mark after them.
        #expect(headings.count == expected.count, "\(headings)")
        for (heading, words) in zip(headings, expected) {
            #expect(Self.squashed(heading).hasPrefix(Self.squashed(words)), "\(heading) is not \(words)")
        }
    }

    @Test("Links: each contents row to its document's heading, each document's citation and address, the prose link and a block row's address, each annotation in its link element")
    func links() async throws {
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        let (pdf, tags, _) = try await Self.everything()
        let root = try #require(tags.structureTree)
        let links = Self.all("Link", in: root)
        let annotations = (0..<pdf.pageCount).flatMap { pdf.page(at: $0)?.annotations ?? [] }
        #expect(links.allSatisfy { !$0.annotations.isEmpty && !Self.words(tags.text(of: $0)).isEmpty },
                "a link element holds no annotation or no words: \(links.map { Self.words(tags.text(of: $0)) })")
        #expect(links.flatMap(\.annotations).count == annotations.count,
                "\(annotations.count) annotations, \(links.flatMap(\.annotations).count) of them in the tree")
        // The contents rows: one link each, inside its item, to its document's first line, on the page its document begins,
        // found by its address, a line no wrap breaks (d9, at index depth, prints none: by its title).
        let pages = ["frus1961-63v11/d7", "frus1961-63v11/d8", "Cuban Missile Crisis — d9", "frus1958-60v06/d10",
                     "frus1961-63v11b/d7", "frus1961-63v11/d11"].map { words in
            (1..<pdf.pageCount).first { (pdf.page(at: $0)?.string ?? "").contains(words) } ?? -1
        }
        let rows = Self.all("TOCI", in: root).filter { $0.elements.contains { $0.type == "Link" } }
        #expect(rows.map { Set($0.elements.flatMap(\.targets)) } == pages.map { ["#page \($0)"] },
                "the rows lead to \(rows.map { $0.elements.flatMap(\.targets) }), the documents begin on \(pages)")
        let targets = annotations.compactMap { $0.destination?.page.map { pdf.index(for: $0) } }
        #expect(targets.reduce(into: [Int]()) { if $0.last != $1 { $0.append($1) } } == pages,
                "PDFKit reads the rows as leading to \(targets)")
        // The addresses, by link element: each document's twice (its citation and its address), the prose link's and the
        // archive row's twice (its text and its printed address). A link whose words wrap holds an annotation per line.
        let linked = links.compactMap { Set($0.targets).count == 1 ? $0.targets.first : nil }.filter { !$0.hasPrefix("#") }
        #expect(links.allSatisfy { Set($0.targets).count == 1 }, "a link leads to two places: \(links.map(\.targets))")
        let documents = ["frus1961-63v11/d7", "frus1961-63v11/d8", "frus1958-60v06/d10", "frus1961-63v11b/d7", "frus1961-63v11/d11"]
            .map { "https://history.state.gov/historicaldocuments/\($0)" }
        for address in documents {
            #expect(linked.filter { $0 == address }.count == 2, "\(address) is linked \(linked.filter { $0 == address }.count) times")
        }
        #expect(linked.filter { $0 == "https://history.state.gov/" }.count == 1, "the prose link")
        #expect(linked.filter { $0 == "https://catalog.archives.gov/id/302021" }.count == 2, "the archive row's text and address")
        #expect(linked.count == documents.count * 2 + 3, "\(linked)")
        #expect(Set(annotations.compactMap { $0.url?.absoluteString }) == Set(linked))
    }

    @Test("A table is a table of rows of cells; a list a list of items, each a label and a body; a footnote a note")
    func tablesListsAndNotes() async throws {
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        let (_, tags, _) = try await Self.everything()
        let root = try #require(tags.structureTree)
        let tables = Self.all("Table", in: root)
        let telegram = try #require(tables.first, "no table in the tree")
        #expect(telegram.elements.map(\.type) == ["TR", "TR"], "\(Self.outline(tags, telegram))")
        #expect(telegram.elements.map { $0.elements.map { Self.words(tags.text(of: $0)) } } == [["Ship", "Position"], ["Alpha", "North of the line"]])
        #expect(telegram.elements.allSatisfy { $0.elements.allSatisfy { $0.type == "TD" } })
        let list = try #require(Self.all("L", in: root).first, "no list in the tree")
        #expect(list.elements.map(\.type) == ["Caption", "LI", "LI"], "\(Self.outline(tags, list))")
        #expect(list.elements.dropFirst().map { $0.elements.map { Self.words(tags.text(of: $0)) } }
                == [["1.", "The line would hold."], ["2.", "The allies had been told."]])
        #expect(Self.words(tags.text(of: list.elements[0])) == "Points made:")
        // The telegram's footnote: a note, its number a label.
        let notes = Self.all("Note", in: root)
        #expect(notes.contains { $0.elements.first?.type == "Lbl" && Self.words(tags.text(of: $0)).contains("See Document 6.") },
                "\(notes.map { Self.outline(tags, $0) })")
        // The block's rows: a list of items, each a body; the archive row's text a link.
        let sources = try #require(root.elements.first { $0.type == "Sect" && Self.words(tags.text(of: $0)).hasPrefix("Sources & Archives") })
        let rows = try #require(sources.elements.first { $0.type == "L" }, "\(Self.outline(tags, sources))")
        #expect(rows.elements.count == 3 && rows.elements.allSatisfy { $0.type == "LI" && $0.elements.map(\.type) == ["LBody"] })
    }

    @Test("A figure: the word cloud's description is its caption; a figure whose image is not on the device is its paragraphs")
    func figures() async throws {
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        let (_, tags, _) = try await Self.everything(wordCloud: true)
        let root = try #require(tags.structureTree)
        let figures = Self.all("Figure", in: root)
        // The cloud's figure first, on its page; the telegram's under its text.
        let cloud = try #require(figures.first)
        let caption = try #require(cloud.elements.first { $0.type == "Caption" }, "\(Self.outline(tags, cloud))")
        #expect(Self.words(tags.text(of: caption)).hasPrefix("Word cloud of this collection’s most frequent terms, led by"),
                "\(tags.text(of: caption))")
        #expect(!cloud.content.isEmpty, "the image is not the figure's content")
        // The telegram's image is not on the device, so nothing of its figure is a figure: its head and its placeholder
        // are paragraphs, as they print, and PDFKit's text, which leaves out a figure's own, keeps them.
        #expect(figures.count == 1, "\(figures.map { Self.outline(tags, $0) })")
        let paragraphs = Self.all("P", in: root).map { Self.words(tags.text(of: $0)) }
        #expect(paragraphs.contains("The quarantine line") && paragraphs.contains("[Figure]"), "\(paragraphs)")
        // The cloud's tables follow its figure: a table with a caption, a header row of header cells, rows of data cells.
        let table = try #require(Self.all("Table", in: root).first)
        #expect(table.elements.first?.type == "Caption" && table.elements.dropFirst().first?.elements.allSatisfy { $0.type == "TH" } == true)
        #expect(table.elements.dropFirst().first?.elements.map { Self.words(tags.text(of: $0)) } == ["Term", "Occurrences"],
                "\(Self.outline(tags, table))")
        #expect(table.elements.dropFirst(2).allSatisfy { $0.type == "TR" && $0.elements.allSatisfy { $0.type == "TD" } })
    }

    @Test("A figure's image is its figure's content, under its head")
    func figureImage() async throws {
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        try await FigureTestImages.withLibrary { library in
            #expect(library.store(try FigureTestImages.png(width: 300, height: 200), volumeId: "frus1961-63v11", fileName: "fig1.png"))
            let model = try await ListShapeFixtures.renderModel(F.telegramXML,
                                                                converter: ASTToRenderNodeConverter(volumeId: "frus1961-63v11"))
            let items: [CollectionExportItem] = [.document(CollectionExportDocument(
                documentId: "d7", volumeId: "frus1961-63v11", sortOrder: 0, title: "d7", bodyText: buildFlatText(from: model),
                citation: "Foreign Relations of the United States, 1961–1963, Volume XI, Document 7.", renderModel: model))]
            let (_, tags, data) = try await Self.export(CollectionExportMetadata(name: "Figure", note: nil), items,
                                                         CollectionExportOptions(), figures: FigureImageStore(library: library))
            let root = try #require(tags.structureTree)
            let figure = try #require(Self.all("Figure", in: root).first)
            #expect(figure.elements.map(\.type) == ["Caption"], "\(Self.outline(tags, figure))")
            // Its own content: the line its image stands in, and the image, drawn after the text, in a sequence of its own.
            #expect(figure.content.count >= 2, "the figure holds \(figure.content.count) sequences of its own")
            #expect(!data.isEmpty)
        }
    }

    @Test("A paragraph that runs over a page break is one paragraph, its words on both pages")
    func paragraphAcrossAPage() async throws {
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        let body = String(repeating: "The negotiations continued through the afternoon and into the evening. ", count: 100)
        let items: [CollectionExportItem] = [.document(CollectionExportDocument(
            documentId: "d1", volumeId: "frus1961-63v11", sortOrder: 0, title: "d1", bodyText: body,
            citation: "Foreign Relations of the United States, 1961–1963, Volume XI, Document 1."))]
        let (pdf, tags, _) = try await Self.export(CollectionExportMetadata(name: "Long", note: nil), items, CollectionExportOptions())
        #expect(pdf.pageCount == 3, "cover and two pages of text: \(pdf.pageCount)")
        let root = try #require(tags.structureTree)
        let paragraph = try #require(Self.all("P", in: root).first { Self.squashed(tags.text(of: $0)).hasPrefix("Thenegotiations") })
        #expect(Set(paragraph.content.compactMap(\.page)) == [1, 2], "the paragraph's content is on pages \(paragraph.content.map(\.page))")
        #expect(Self.squashed(tags.text(of: paragraph)) == Self.squashed(body))
    }

    @Test("Without tags — before iOS and macOS 27, or with the writer turned off — the PDF has its title and links and no tree")
    func untagged() async throws {
        let (pdf, tags, _) = try await Self.everything(writesTags: false)
        #expect(!tags.isMarked && tags.structureTree == nil)
        #expect(tags.title == "The Crisis: A Reader")
        let annotations = (0..<pdf.pageCount).flatMap { pdf.page(at: $0)?.annotations ?? [] }
        let pages = Set(annotations.compactMap { $0.destination?.page.map { pdf.index(for: $0) } })
        #expect(pages.count == 6, "the contents rows lead to pages \(pages.sorted())")
        #expect(Set(annotations.compactMap { $0.url?.absoluteString }).count == 7, "\(annotations.compactMap(\.url))")
    }

    @Test("The tags change no pixel: each page of the tagged PDF draws what the untagged one draws")
    func noPixelChanges() async throws {
        guard #available(iOS 27.0, macOS 27.0, *) else { return }
        let tagged = try await Self.everything(wordCloud: true).pdf
        let untagged = try await Self.everything(wordCloud: true, writesTags: false).pdf
        #expect(tagged.pageCount == untagged.pageCount)
        func pixels(_ page: PDFPage) throws -> [UInt8] {
            let box = page.bounds(for: .mediaBox)
            let width = Int(box.width * 2), height = Int(box.height * 2)
            let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                                                 space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
            context.setFillColor(gray: 1, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            context.scaleBy(x: 2, y: 2)
            context.drawPDFPage(try #require(page.pageRef))
            let image = try #require(context.makeImage())
            return [UInt8](try #require(image.dataProvider?.data) as Data)
        }
        for index in 0..<min(tagged.pageCount, untagged.pageCount) {
            let a = try pixels(try #require(tagged.page(at: index))), b = try pixels(try #require(untagged.page(at: index)))
            let differing = zip(a, b).filter { $0 != $1 }.count
            #expect(differing == 0, "page \(index + 1): \(differing) of \(a.count) pixels differ")
        }
    }
}

// MARK: - CollectionAttachmentTests

/// How a `CollectionEntry` is attached to its `Collection` — the relationship, not just the id.
///
/// ## The asymmetry these pin
/// Four attach paths existed and three assigned `entry.collection = collection` (the inverse),
/// letting SwiftData maintain `Collection.documentEntries` from it:
/// `CollectionExcerpts.append`, `CollectionExcerpts.appendToCollection`,
/// `CollectionDocumentDiscovery.appendEntries` and `CaptureStateSeeder.seed`. The fourth —
/// `CollectionPickerSheet.addDocument`, the document branch — instead did
/// `collection.documentEntries?.append(entry)`, which is a **total no-op** while that
/// relationship is `nil`: nothing is appended and the inverse is never set.
///
/// ## The measurements these encode
/// `documentEntries` is `nil` on a constructed collection and on an inserted-but-unsaved one, and
/// `Optional([])` from the first save onward. So the old picker line was correct for every saved
/// collection and silently wrong for one created moments earlier — which the picker's own
/// "New Collection" button does. `CollectionEditorView` saves on the first name keystroke
/// (`CollectionEditorCommit.name`, from the name field's own binding), so a named collection closes the window;
/// nothing guarantees it otherwise.
///
/// The orphan is permanent: a later save does not repair it, and `DuplicateRecordCleanup`
/// re-parents only entries that already carry a `collection`.
///
/// Version history:
///   1.0 — the picker's document branch moved onto the shared inverse-assigning factory
@Suite("Collection entry attachment")
struct CollectionAttachmentTests {

    /// The precondition the whole defect rests on. Stated as its own test so that if a future
    /// SwiftData release starts materialising the relationship as `[]` at insert, this fails
    /// **here** — naming the changed platform behaviour — rather than quietly turning the two
    /// tests below into tautologies that pass against a reverted fix.
    @Test("`documentEntries` is nil until the collection's first save, then []")
    @MainActor
    func relationshipIsNilBeforeFirstSave() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        let collection = Collection(name: "Backchannel")
        #expect(collection.documentEntries == nil, """
            A constructed collection's relationship is nil, not []. If this now holds [], the \
            optional-chained append is no longer a no-op and the two tests below no longer \
            distinguish the fix from the bug.
            """)

        context.insert(collection)
        #expect(collection.documentEntries == nil,
                "Inserting does not materialise the relationship — only saving does.")

        try context.save()
        #expect(collection.documentEntries?.isEmpty == true,
                "After the first save the relationship is Optional([]), so an append would work.")
    }

    /// The regression test. Drives the real emitter — `CollectionPickerSheet.addDocument` routes
    /// straight to this factory — against a collection whose `documentEntries` is nil, and asserts
    /// the entry is reachable **both** ways.
    ///
    /// This fails on the old code: the append no-ops, so `documentEntries` stays nil and
    /// `entry.collection` stays nil, while `collectionId` is set either way. Asserting only the id
    /// (or only one direction) would pass against the bug.
    @Test("Adding to an unsaved collection links the entry in both directions")
    @MainActor
    func appendToUnsavedCollectionLinksBothWays() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        // Exactly the state the picker's "New Collection" button leaves behind: inserted, never
        // saved, so the relationship is still nil.
        let collection = Collection(name: "Created moments ago")
        context.insert(collection)
        try #require(collection.documentEntries == nil)

        let entry = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d12", volumeId: "frus1969-76v01",
            collection: collection, modelContext: context)

        // Direction 1 — the relationship-keyed readers (the editors, export, the document count,
        // `ResearchRailView.distinctCollections`, the picker's own duplicate guard).
        #expect(collection.documentEntries?.count == 1, """
            The entry is not reachable from the collection. This is the defect: \
            `collection.documentEntries?.append(entry)` against a nil relationship appends nothing.
            """)
        #expect(collection.documentEntries?.first?.documentId == "d12")

        // Direction 2 — the inverse, which is what `ResearchRailView.distinctCollections` reads
        // and drops the entry for when it is nil.
        #expect(entry.collection?.id == collection.id, """
            The inverse is unset, so the entry is an orphan carrying only `collectionId` — \
            counted by the id-keyed readers and invisible to every relationship-keyed one.
            """)

        // Direction 3 — the plain id, which was ALWAYS set. Pinned so a future reader can see
        // that this is the property that masked the defect, not evidence the attach worked.
        #expect(entry.collectionId == collection.id)

        // And it survives the save that the old code's orphan never recovered from.
        try context.save()
        let refetched = try #require(try ModelContext(container)
            .fetch(FetchDescriptor<Collection>()).first)
        #expect(refetched.documentEntries?.count == 1)
    }

    /// The saved-collection case, which the old code handled correctly — pinned so the fix is not
    /// mistaken for a behaviour change, and so a "fix" that double-linked would be caught.
    @Test("Adding to a saved collection appends exactly one entry, at max sortOrder + 1")
    @MainActor
    func appendToSavedCollectionDoesNotDuplicate() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        let collection = Collection(name: "Saved")
        context.insert(collection)
        try context.save()
        try #require(collection.documentEntries?.isEmpty == true)

        let first = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d1", volumeId: "v1", collection: collection, modelContext: context)
        let second = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d2", volumeId: "v1", collection: collection, modelContext: context)
        try context.save()

        // Assigning the inverse already adds to `documentEntries`; the relationship is idempotent,
        // so neither entry lands twice.
        #expect(collection.documentEntries?.count == 2)
        #expect(try ModelContext(container)
            .fetch(FetchDescriptor<CollectionEntry>()).count == 2)

        // End of the list, no renumbering — the `max + 1` contract this overload exists for.
        #expect(first.sortOrder == 0)
        #expect(second.sortOrder == 1)
    }

    // MARK: appendDocuments (#1576 lane 2)

    /// A document reference in volume `v1`.
    private func ref(_ documentId: String) -> CollectionDocumentRef {
        CollectionDocumentRef(volumeId: "v1", documentId: documentId)
    }

    /// The `.document` entries a fresh context reads for the store's one collection, in position
    /// order. A fresh context reads only what was saved.
    @MainActor
    private func savedDocuments(in container: ModelContainer) throws -> [CollectionEntry] {
        try ModelContext(container).fetch(FetchDescriptor<CollectionEntry>())
            .filter { $0.entryKind == .document }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    /// The bulk add against the state the picker's New Collection button leaves: inserted and
    /// never saved, so `documentEntries` is nil. Both directions are asserted, and a second
    /// context reads the rows, which only a save puts there.
    @Test("A bulk add to a never-saved collection links each entry both ways, and saves")
    @MainActor
    func appendDocumentsLinksBothWaysAndSaves() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Created moments ago")
        context.insert(collection)
        try #require(collection.documentEntries == nil)

        let outcome = try CollectionDocumentDiscovery.appendDocuments(
            [ref("d1"), ref("d2")], to: collection, modelContext: context)

        #expect(outcome.insertedCount == 2)
        #expect(outcome.alreadyPresent == 0)
        let entries = try #require(collection.documentEntries)
        #expect(entries.count == 2, "the entries are not reachable from the collection")
        #expect(entries.allSatisfy { $0.collection?.id == collection.id }, "the inverse is unset")
        #expect(entries.allSatisfy { $0.collectionId == collection.id })
        #expect(Set(entries.map(\.id)) == Set(outcome.insertedEntryIds))

        #expect(!context.hasChanges, "the add must save, not leave a thousand entries to the next autosave")
        let saved = try savedDocuments(in: container)
        #expect(saved.map(\.documentId) == ["d1", "d2"], "a second context does not see the rows: nothing was saved")
        let refetched = try #require(try ModelContext(container).fetch(FetchDescriptor<Collection>()).first)
        #expect(refetched.documentEntries?.count == 2)
    }

    /// Decision 3: a document already in the collection is skipped and counted. The collection
    /// holds `d1` at position 3 and `d2` at position 7, so "after the maximum" is 8 and not the
    /// count, 2.
    @Test("Five documents with two present adds three, in order, after the highest position")
    @MainActor
    func appendDocumentsSkipsWhatIsPresent() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Chile")
        context.insert(collection)
        for (documentId, position) in [("d1", 3), ("d2", 7)] {
            let entry = CollectionEntry(collectionId: collection.id, documentId: documentId,
                                        volumeId: "v1", sortOrder: position)
            entry.collection = collection
            context.insert(entry)
        }
        try context.save()

        let outcome = try CollectionDocumentDiscovery.appendDocuments(
            [ref("d5"), ref("d1"), ref("d3"), ref("d2"), ref("d4")], to: collection, modelContext: context)

        #expect(outcome.insertedCount == 3)
        #expect(outcome.alreadyPresent == 2)
        let saved = try savedDocuments(in: container)
        #expect(saved.map(\.documentId) == ["d1", "d2", "d5", "d3", "d4"],
                "the three new documents sit after the two held, in the order given")
        #expect(saved.map(\.sortOrder) == [3, 7, 8, 9, 10], "ascending from one past the highest position")
        // The ids come back in the order given, which is what an undo walks.
        let byId = Dictionary(uniqueKeysWithValues: saved.map { ($0.id, $0.documentId) })
        #expect(outcome.insertedEntryIds.map { byId[$0] } == ["d5", "d3", "d4"])
        #expect(collection.documentCount == 5)
    }

    /// An excerpt carries its document's volume and document identifiers. Read as the document,
    /// it would block the add and leave the collection with the excerpt and "0 documents".
    @Test("An excerpt of the same document does not count as present")
    @MainActor
    func appendDocumentsDoesNotCountAnExcerpt() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Suez")
        context.insert(collection)
        let excerpt = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: "v1", sortOrder: 0)
        excerpt.entryKind = .excerpt
        excerpt.collection = collection
        context.insert(excerpt)
        try context.save()
        try #require(collection.documentCount == 0)

        let outcome = try CollectionDocumentDiscovery.appendDocuments([ref("d1")], to: collection, modelContext: context)

        #expect(outcome.insertedCount == 1)
        #expect(outcome.alreadyPresent == 0)
        #expect(collection.documentCount == 1)
        #expect(try savedDocuments(in: container).map(\.sortOrder) == [1], "after the excerpt, which keeps its place")
    }

    /// Volume `v2`'s `d1` is another document: presence is the pair, not the document id alone.
    @Test("The same document id in another volume is another document")
    @MainActor
    func appendDocumentsKeysOnVolumeAndDocument() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Two volumes")
        context.insert(collection)
        try CollectionDocumentDiscovery.appendDocuments([ref("d1")], to: collection, modelContext: context)

        let outcome = try CollectionDocumentDiscovery.appendDocuments(
            [CollectionDocumentRef(volumeId: "v2", documentId: "d1"), ref("d1")],
            to: collection, modelContext: context)

        #expect(outcome.insertedCount == 1)
        #expect(outcome.alreadyPresent == 1)
        #expect(try savedDocuments(in: container).map(\.volumeId) == ["v1", "v2"])
    }

    @Test("A document named twice in the list is added once, and is not counted as present")
    @MainActor
    func appendDocumentsAddsARepeatOnce() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Repeats")
        context.insert(collection)

        let outcome = try CollectionDocumentDiscovery.appendDocuments(
            [ref("d1"), ref("d2"), ref("d1")], to: collection, modelContext: context)

        #expect(outcome.insertedCount == 2)
        #expect(outcome.alreadyPresent == 0, "a repeat in the list is one document asked for, not one found")
        #expect(try savedDocuments(in: container).map(\.documentId) == ["d1", "d2"])
    }

    /// With every document held there is nothing to write: no entry, no save, and the collection
    /// is not moved to the top of the picker by a `lastModified` it did not earn.
    @Test("With every document present nothing is written")
    @MainActor
    func appendDocumentsWritesNothingWhenAllArePresent() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Already there")
        context.insert(collection)
        try CollectionDocumentDiscovery.appendDocuments([ref("d1"), ref("d2")], to: collection, modelContext: context)
        let stamp = Date(timeIntervalSince1970: 1_000)
        collection.lastModified = stamp
        try context.save()

        let outcome = try CollectionDocumentDiscovery.appendDocuments(
            [ref("d2"), ref("d1")], to: collection, modelContext: context)

        #expect(outcome.insertedEntryIds.isEmpty)
        #expect(outcome.alreadyPresent == 2)
        #expect(collection.lastModified == stamp)
        #expect(!context.hasChanges)
        #expect(try savedDocuments(in: container).count == 2)
    }

    @Test("An add that inserts something sets the collection's lastModified")
    @MainActor
    func appendDocumentsStampsTheCollection() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Stamped")
        context.insert(collection)
        let stamp = Date(timeIntervalSince1970: 1_000)
        collection.lastModified = stamp
        try context.save()

        try CollectionDocumentDiscovery.appendDocuments([ref("d1")], to: collection, modelContext: context)

        let after = try #require(collection.lastModified)
        #expect(after > stamp)
        let refetched = try #require(try ModelContext(container).fetch(FetchDescriptor<Collection>()).first)
        #expect(refetched.lastModified == after, "the stamp is saved with the entries")
    }

    /// An entry deleted from the context is still listed by `documentEntries` until the context
    /// processes the deletion. It is not content, so its document can be added again in the
    /// same turn.
    @Test("A document whose entry was just deleted is not counted as present")
    @MainActor
    func appendDocumentsIgnoresADeletedEntry() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Removed and added")
        context.insert(collection)
        try CollectionDocumentDiscovery.appendDocuments([ref("d1")], to: collection, modelContext: context)
        let entry = try #require(collection.documentEntries?.first)
        context.delete(entry)
        try #require(entry.isDeleted)

        let outcome = try CollectionDocumentDiscovery.appendDocuments([ref("d1")], to: collection, modelContext: context)

        #expect(outcome.insertedCount == 1)
        #expect(outcome.alreadyPresent == 0)
        #expect(try savedDocuments(in: container).count == 1)
    }

    /// #1593: a smart collection's preview, exports and Archives Visit list are built from its
    /// saved search, so an entry added by hand is in none of them.
    @Test("A smart collection is refused, and nothing is written")
    @MainActor
    func appendDocumentsRefusesASmartCollection() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Berlin, as searched")
        collection.savedSearchId = UUID()
        context.insert(collection)
        try context.save()

        #expect(throws: CollectionDocumentAppendRefusal.smartCollection) {
            try CollectionDocumentDiscovery.appendDocuments([self.ref("d1")], to: collection, modelContext: context)
        }
        #expect(!context.hasChanges)
        #expect(try savedDocuments(in: container).isEmpty)
    }

    /// Decision 5. A thousand is taken; a thousand and one is refused before anything is written.
    /// The limit counts documents, so a thousand named twice each is a thousand.
    @Test("A list over the limit is refused, and a list at the limit is taken")
    @MainActor
    func appendDocumentsHoldsTheLimit() throws {
        let limit = CollectionDocumentDiscovery.bulkDocumentLimit
        #expect(limit == 1_000)
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "At the limit")
        context.insert(collection)
        try context.save()
        let overLimit = (1...(limit + 1)).map { ref("d\($0)") }

        #expect(throws: CollectionDocumentAppendRefusal.overLimit(count: limit + 1, limit: limit)) {
            try CollectionDocumentDiscovery.appendDocuments(overLimit, to: collection, modelContext: context)
        }
        #expect(!context.hasChanges)
        #expect(try savedDocuments(in: container).isEmpty)

        let atLimit = Array(overLimit.prefix(limit))
        let outcome = try CollectionDocumentDiscovery.appendDocuments(
            atLimit + atLimit, to: collection, modelContext: context)
        #expect(outcome.insertedCount == limit)
        #expect(try savedDocuments(in: container).count == limit)

        // The limit is on what one command carries, not on what is left to add: with the
        // thousand held, the thousand and one would add a single document, and is still refused.
        #expect(throws: CollectionDocumentAppendRefusal.overLimit(count: limit + 1, limit: limit)) {
            try CollectionDocumentDiscovery.appendDocuments(overLimit, to: collection, modelContext: context)
        }
        #expect(try savedDocuments(in: container).count == limit)
    }

    /// An error a test's save throws, to stand for a store that refuses the write.
    private struct SaveRefused: Error, Equatable {}

    /// A save that fails must add nothing. Left in the context, the entries would be counted by
    /// the collection's row behind an alert saying they were not added, read as present by the
    /// next attempt, and written by whatever saved next.
    @Test("A save that fails takes the entries back out, and the next attempt adds them")
    @MainActor
    func appendDocumentsTakesBackAFailedSave() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Refused once")
        context.insert(collection)
        try CollectionDocumentDiscovery.appendDocuments([ref("d1")], to: collection, modelContext: context)
        let stamp = Date(timeIntervalSince1970: 1_000)
        collection.lastModified = stamp
        try context.save()

        #expect(throws: SaveRefused()) {
            try CollectionDocumentDiscovery.appendDocuments(
                [self.ref("d1"), self.ref("d2"), self.ref("d3")], to: collection, modelContext: context,
                save: { _ in throw SaveRefused() })
        }

        #expect(collection.documentCount == 1, "the row behind the alert must not count what was not added")
        #expect(CollectionEntryOrdering.liveEntries(of: collection).map(\.documentId) == ["d1"])
        #expect(collection.lastModified == stamp, "the collection was not changed, so its stamp is put back")
        // Whatever saves next must not write the refused batch.
        try context.save()
        #expect(try savedDocuments(in: container).map(\.documentId) == ["d1"])

        // A second attempt finds them missing, not held, and adds them after the one that was.
        let outcome = try CollectionDocumentDiscovery.appendDocuments(
            [ref("d1"), ref("d2"), ref("d3")], to: collection, modelContext: context)
        #expect(outcome.insertedCount == 2)
        #expect(outcome.alreadyPresent == 1)
        #expect(try savedDocuments(in: container).map(\.documentId) == ["d1", "d2", "d3"])
    }
}

// MARK: - CollectionEditorNamingTests (#1359, #1413, #1415)

/// The collection editor's title reads the collection's name, and the editor's name field follows a rename made
/// somewhere else instead of writing the old name back over it (#1359). The editor also keeps what the reader types in
/// Collection settings however they leave it (#1415), and what a heading's Section defaults sheet writes is neither
/// hidden from the editor nor overwritten by its next edit (#1413).
///
/// ## Four layers
/// - **The rules** are called directly: `CollectionEditorNaming` (what the navigation bar says for a saved name, and
///   when the name field and the saved name agree) and `CollectionEditorCommit` (when an edit is written, and how).
/// - **The modifier**, `FrontMatterModelSync`, is HOSTED on its own: put in a real window over bindings into an
///   `@Observable` stand-in for the editor's `@State`, so a write to the model reaches it through SwiftUI's own
///   observation and `onChange`, the mechanism the editor relies on. That is where each follow and its whitespace
///   guard are pinned, because only the stand-in can set a field to a pasted value. It builds its OWN call to the
///   modifier, so it cannot see how the editor calls it.
/// - **The editor**, `CollectionEditorView` itself, is hosted too, with a real `AppState` and container, and watched
///   through the model and UIKit: a change made elsewhere reaches its fields and survives its next edit, following
///   one writes nothing back, and an edit typed on its covered Collection settings screen is written and saved as it
///   is typed. Those catch what the stand-in cannot — the editor passing the modifier a binding it cannot write, or
///   saving from an `onChange` (#1359 removed one for the name; #1415 removed the rest).
/// - **The wiring nothing hosted reaches** — the three front-matter toggles and the smart link — is pinned by reading
///   the editor's source (`everyEditorControlCommitsThroughItsBinding`).
///
/// **A negative assertion needs a positive signal.** "The field was not rewritten" and "nothing was written" are only
/// evidence once an update pass that could have done it has demonstrably run. So each such test waits for something
/// the same pass carries: a front-matter flag followed by the same modifier, or, in the real editor, the navigation
/// bar showing a later rename.
///
/// **Hosting decides whether the covered-editor tests can fail** (`RealEditorHost`): only an editor PUSHED onto a
/// stack, as the Collections tab shows it, stops running `onChange` when Collection settings covers it. They use
/// `pushed: true`. They were measured failing on the pre-#1415 editor on an iPhone 17 host; the host forces the compact
/// layout, so an iPad host should draw the same screens, but none was run on one.
///
/// `CollectionEditorTitleTests` (UI) drives the real title, the Collections-tab exit and the Section defaults sheet on
/// iPhone and iPad; this suite is where the rename follow is tested, because nothing in the app's own UI can rename a
/// collection while its editor is open on iOS in the same window — the writers are another iPad window and iCloud.
///
/// Version history:
///   1.0 — #1359: initial implementation
///   1.1 — #1359 review: the real editor hosted; the new-collection session; the macOS pane's call sites; a real name
///         edit saves exactly once
///   1.2 — #1359 review, round 2: the session judges "untouched" from the model; a list row's name (`listName`), and
///         the Add to Collection picker's and the Research rail's rows read
///   1.3 — #1415 / #1413: the editor hosted pushed; edits on its covered settings screen; the Section defaults follows;
///         `CollectionEditorCommit`'s rules; the wiring scan. The modifier no longer saves, so its save-count tests
///         became rule tests, and "Following a rename does not save it again" was retired — the modifier has no way to
///         save, and the real editor's echo test covers the claim
///   1.4 — #1415 / #1413 review, round 1: the per-field test sets a smart link from elsewhere, so an edit that writes
///         every field again fails it (the name could not show that); the scan finds a link assignment however it is
///         spelled, and any `$linkedSavedSearchId` binding
///   1.5 — #1416 merged with #1415 / #1413: the real editor under both of its follows at once — an entry, a rename and
///         a description from one outside change — which must write none of them back; `RealEditorHost.openSettings()`
///         waits for the settings screen's push to finish and its name field to be drawn, not only for its title
@Suite("Collection editor naming and edits — #1359, #1413, #1415", .serialized)
@MainActor
struct CollectionEditorNamingTests {

    /// The three optional text fields the editor follows from the model and commits one at a time (#1413): its
    /// description (`note`), subtitle and author line — the three a heading's Section defaults sheet also writes.
    enum OptionalText: String, CaseIterable, Sendable {
        /// The description.
        case note
        /// The title-page subtitle.
        case subtitle
        /// The title-page author line.
        case authorLine

        /// The collection property the field shows and writes.
        var keyPath: ReferenceWritableKeyPath<Collection, String?> {
            switch self {
            case .note: \.note
            case .subtitle: \.subtitle
            case .authorLine: \.authorLine
            }
        }
    }

    // MARK: - The title

    @Test("The title is the saved name, trimmed")
    func titleReadsTheSavedName() {
        #expect(CollectionEditorNaming.navigationTitle(savedName: "Cuban Missile Crisis", isNewCollection: false)
                == "Cuban Missile Crisis")
        // A collection this editor created reads its name as soon as it has one, not "New Collection".
        #expect(CollectionEditorNaming.navigationTitle(savedName: "Cuban Missile Crisis", isNewCollection: true)
                == "Cuban Missile Crisis")
        // A name written untrimmed by another writer is shown the way this editor would have saved it.
        #expect(CollectionEditorNaming.navigationTitle(savedName: "  Berlin Crisis \n", isNewCollection: false)
                == "Berlin Crisis")
    }

    /// Each fallback branch has its own expectation: the collection this editor created, one it opened, and a name
    /// that is only whitespace, which is no name.
    @Test("With no name, the title says how the editor was opened")
    func titleFallsBackByHowTheEditorWasOpened() {
        #expect(CollectionEditorNaming.navigationTitle(savedName: "", isNewCollection: true) == "New Collection")
        #expect(CollectionEditorNaming.navigationTitle(savedName: "", isNewCollection: false)
                == "Untitled Collection")
        #expect(CollectionEditorNaming.navigationTitle(savedName: "   ", isNewCollection: false)
                == "Untitled Collection")
    }

    /// What a list row prints. The fallback is the case the rule exists for: a new collection is in the store, with no
    /// name, for as long as its editor waits in the Collections tab.
    @Test("A list row prints the saved name, trimmed, or \"Untitled Collection\"")
    func listNameFallsBackToUntitled() {
        #expect(CollectionEditorNaming.listName(savedName: "Cuban Missile Crisis") == "Cuban Missile Crisis")
        #expect(CollectionEditorNaming.listName(savedName: "  Berlin Crisis \n") == "Berlin Crisis")
        #expect(CollectionEditorNaming.listName(savedName: "") == "Untitled Collection")
        #expect(CollectionEditorNaming.listName(savedName: "   ") == "Untitled Collection")
    }

    @Test("A word cloud of an unnamed collection is titled \"Untitled Collection\", not blank")
    func wordCloudTitlesAnUnnamedCollection() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "  ")
        context.insert(collection)
        let resolver = WordCloudScopeResolver(manifestStore: ManifestStore(bundledEntries: []), pipeline: nil,
                                              searchService: nil, modelContext: context)
        let resolved = try await resolver.resolve(.collection(id: collection.id))
        #expect(resolved.title == CollectionEditorNaming.listName(savedName: ""))
        #expect(!resolved.title.trimmingCharacters(in: .whitespaces).isEmpty)
        withExtendedLifetime(container) {}
    }

    // MARK: - Agreement

    /// Agreement is the test both directions of the sync turn on. Whitespace is the conjunct worth a fixture each way:
    /// the editor trims before it saves, so a field holding a space the user has just typed says the same thing as
    /// the saved name — and treating it as a disagreement would save for nothing on the save side, and on the follow
    /// side delete the whitespace of a pasted name under the user's cursor.
    @Test("The field agrees with the saved name once both are trimmed")
    func fieldAgreesWithTheSavedNameOnceTrimmed() {
        #expect(CollectionEditorNaming.fieldAgrees("Cuban Missile Crisis", withSavedName: "Cuban Missile Crisis"))
        #expect(CollectionEditorNaming.fieldAgrees("Cuban Missile Crisis ", withSavedName: "Cuban Missile Crisis"))
        #expect(CollectionEditorNaming.fieldAgrees(" Cuban Missile Crisis", withSavedName: "Cuban Missile Crisis"))
        #expect(CollectionEditorNaming.fieldAgrees("Cuban Missile Crisis", withSavedName: "Cuban Missile Crisis  "))
        #expect(CollectionEditorNaming.fieldAgrees("   ", withSavedName: ""))
        #expect(!CollectionEditorNaming.fieldAgrees("Cuban Missile Crisis", withSavedName: "Berlin Crisis"))
        #expect(!CollectionEditorNaming.fieldAgrees("Cuban Missile Crisis", withSavedName: ""))
        #expect(!CollectionEditorNaming.fieldAgrees("", withSavedName: "Cuban Missile Crisis"))
    }

    // MARK: - The macOS collection window

    /// No test target runs macOS code, so the macOS collection window's two call sites are pinned by reading them:
    /// its title and its name follow must go through the same rules the iOS editor uses. Scoped to
    /// `CollectionDetailPane`, and to the calls themselves — each must be the only one of its kind there, spelled
    /// exactly — so prose about them, or the right call somewhere else, cannot satisfy it.
    @Test("The macOS collection window titles and follows its name through the same rules")
    func macWindowUsesTheSharedNamingRules() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        let start = try #require(source.range(of: "// MARK: - CollectionDetailPane"),
                                 "CollectionDetailPane's MARK is gone — moved or renamed?")
        let end = try #require(source.range(of: "// MARK: - MacEntryRow", range: start.upperBound..<source.endIndex),
                               "The MARK after CollectionDetailPane is gone, so the pane's extent is unknown")
        let code = source[start.upperBound..<end.lowerBound]
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.hasPrefix("//") }

        let titles = code.filter { $0.hasPrefix(".navigationTitle(") }
        #expect(titles == [".navigationTitle(CollectionEditorNaming.navigationTitle(savedName: name, isNewCollection: false))"],
                "CollectionDetailPane's title is not the shared rule for a collection it opened: \(titles)")

        // Since MACCOL the pane follows its name — and its other six fields — through the iOS editor's own follow,
        // `FrontMatterModelSync`, whose name follow compares through `fieldAgrees` (hosted and driven in this suite).
        // `MacCollectionsWindowSourceTests.thePaneFollowsEveryField` reads all seven of its bindings.
        let sync = try #require(code.firstIndex(of: ".modifier(FrontMatterModelSync("),
                                "CollectionDetailPane no longer follows its fields through FrontMatterModelSync")
        #expect(code.filter { $0.hasPrefix(".modifier(FrontMatterModelSync(") }.count == 1,
                "CollectionDetailPane applies FrontMatterModelSync more than once")
        #expect(code[sync + 1] == "collectionName: $name,",
                "CollectionDetailPane's name is not the copy FrontMatterModelSync follows: \(code[sync + 1])")
        #expect(!code.contains { $0.hasPrefix(".onChange(of: collection.name)") },
                "CollectionDetailPane follows collection.name a second way, beside FrontMatterModelSync")
    }

    /// The blank row (#1359 review, round 2). While a new collection's editor waits in the Collections tab, the
    /// collection is in the store with no name, and a document's Add to Collection picker lists it; printed bare, it
    /// was a blank row reading "0 documents". The row's one name-printing call is pinned by reading `collectionRow`:
    /// it must print through `listName`, and nothing there may print the name another way. Hosting the real picker
    /// was tried first and read nothing — in the test host's window it exposed no accessibility label at all, not
    /// even its navigation bar's — so this reads the source, and `listNameFallsBackToUntitled` pins what it prints.
    @Test("The Add to Collection picker's row prints a collection's name through listName")
    func pickerRowUsesListName() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Collections/CollectionPickerSheet.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        let start = try #require(source.range(of: "private func collectionRow(_ collection: Collection) -> some View {"),
                                 "CollectionPickerSheet.collectionRow is gone — moved or renamed?")
        let end = try #require(source.range(of: "// MARK: - macOS Body", range: start.upperBound..<source.endIndex),
                               "The MARK after collectionRow is gone, so its extent is unknown")
        let lines = source[start.upperBound..<end.lowerBound]
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.hasPrefix("//") }
        // #1593: the row's words come from `CollectionPickerRow`, whose `name` is `listName`.
        #expect(lines.contains("let row = CollectionPickerRow(collection)"))
        #expect(lines.contains("Text(row.name)"))
        let names = lines.filter { $0.contains("collection.name") }
        #expect(names.isEmpty, "The picker's row prints a collection's name some other way: \(names)")
        #expect(CollectionPickerRow(savedName: " \n", documentCount: 0, isSmart: false).name == "Untitled Collection")
        #expect(CollectionPickerRow(savedName: "  Suez Crisis ", documentCount: 0, isSmart: false).name
                == CollectionEditorNaming.listName(savedName: "  Suez Crisis "))
    }

    /// The Research rail's Collections section lists the collections a document is in, so a document added from the
    /// rail's own Add to Collection to a new collection whose editor waits in the Collections tab is listed under a
    /// collection with no name. Nothing hosts the rail here, so its one name-printing call is pinned by reading
    /// `collectionsAccordion`: it must print through `listName`, and nothing there may print the name another way.
    @Test("The Research rail's Collections section prints a collection's name through listName")
    func railCollectionsSectionUsesListName() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/DocumentView/ResearchRailView.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        let start = try #require(source.range(of: "private var collectionsAccordion: some View {"),
                                 "ResearchRailView.collectionsAccordion is gone — moved or renamed?")
        let end = try #require(source.range(of: "// MARK: - Classification", range: start.upperBound..<source.endIndex),
                               "The MARK after collectionsAccordion is gone, so its extent is unknown")
        let names = source[start.upperBound..<end.lowerBound]
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.hasPrefix("//") && $0.contains("collection.name") }
        #expect(names == ["Text(CollectionEditorNaming.listName(savedName: collection.name))"],
                "The rail's Collections section prints a collection's name some other way: \(names)")
    }

    #if os(iOS)
    // MARK: - The wiring, hosted

    /// The acceptance case: another writer renames the collection, and the editor's name field says so. Without it
    /// the field keeps the old name, and the reader's next edit to it builds on the name the editor opened with.
    @Test("A rename made elsewhere reaches the editor's name field")
    func aRenameMadeElsewhereReachesTheNameField() async throws {
        try await Self.withHostedEditor(named: "Cuban Missile Crisis") { collection, editor in
            collection.name = "Berlin Crisis"
            let followed = await Self.settle { editor.name == "Berlin Crisis" }
            #expect(followed, "The name field still reads \"\(editor.name)\" after the model was renamed")
        }
    }

    /// #1413: a description, subtitle or author line a heading's Section defaults sheet writes onto the model reaches
    /// the editor's field, so the editor shows it and the reader's next edit there builds on it — and cleared there,
    /// empties it. One run per field, because each has its own follow; each is written untrimmed, as the sheet writes
    /// while the reader types.
    @Test("A description, subtitle or author line written elsewhere reaches the editor's field (#1413)",
          arguments: OptionalText.allCases)
    func anOptionalTextWrittenElsewhereReachesTheField(_ text: OptionalText) async throws {
        try await Self.withHostedEditor(named: "Cuban Missile Crisis") { collection, editor in
            collection[keyPath: text.keyPath] = "Draft "
            #expect(await Self.settle { editor.field(text) == "Draft " },
                    "The \(text) field still reads \"\(editor.field(text))\" after the model was changed")

            // Cleared elsewhere, the field empties too: the saved `nil` reads as an empty field.
            collection[keyPath: text.keyPath] = nil
            #expect(await Self.settle { editor.field(text).isEmpty },
                    "The \(text) field still reads \"\(editor.field(text))\" after the model cleared it")
        }
    }

    /// The editor's own commit, seen from the follow side: the reader has pasted a name ending in a space, the editor's
    /// commit (`CollectionEditorCommit.name`, the rule its name field's binding calls) has written it trimmed, and the
    /// model's change comes back through `onChange`. The field must keep its space — a follow that compared untrimmed
    /// text would delete it under the cursor, and the next word would run into this one.
    ///
    /// Ordinary typing never builds this state (a typed trailing space does not change the trimmed name, so nothing
    /// comes back), which is why `CollectionEditorTitleTests` passes against an untrimmed rule and this fixture does
    /// not. It passes on the pre-#1359 editor too, which followed nothing; the untrimmed-rule mutant is what it kills.
    @Test("The editor's own trimmed commit does not rewrite the name field")
    func theEditorsOwnTrimmedCommitDoesNotRewriteTheField() async throws {
        try await Self.withHostedEditor(named: "Cuban") { collection, editor in
            // The field as the reader left it; the model as the editor's commit leaves it.
            editor.name = "Cuban Missile Crisis "
            try #require(CollectionEditorCommit.name(editor.name, to: collection),
                         "The edit that sets up the fixture was not written")
            try #require(collection.name == "Cuban Missile Crisis", "The commit wrote \"\(collection.name)\"")

            collection.includeColophon = true
            try #require(await Self.settle { editor.includeColophon },
                         "The modifier never carried the marker flag, so no pass is known to have seen the commit")
            #expect(editor.name == "Cuban Missile Crisis ",
                    "The field was rewritten to \"\(editor.name)\"; the trailing space the reader typed is gone")
        }
    }

    /// The same for each of #1413's three follows: the editor's own trimmed commit comes back, and the field keeps the
    /// space the reader typed. One run per field, because each follow has its own agreement guard.
    @Test("The editor's own trimmed commit does not rewrite a description, subtitle or author line (#1413)",
          arguments: OptionalText.allCases)
    func theEditorsOwnTrimmedCommitDoesNotRewriteAnOptionalText(_ text: OptionalText) async throws {
        try await Self.withHostedEditor(named: "Cuban Missile Crisis") { collection, editor in
            editor.setField(text, to: "Draft ")
            try #require(CollectionEditorCommit.text(editor.field(text), to: text.keyPath, of: collection),
                         "The edit that sets up the fixture was not written")
            try #require(collection[keyPath: text.keyPath] == "Draft",
                         "The commit wrote \(String(describing: collection[keyPath: text.keyPath]))")

            collection.includeColophon = true
            try #require(await Self.settle { editor.includeColophon },
                         "The modifier never carried the marker flag, so no pass is known to have seen the commit")
            #expect(editor.field(text) == "Draft ",
                    "The \(text) field was rewritten to \"\(editor.field(text))\"; the reader's trailing space is gone")
        }
    }

    // MARK: - Committing an edit (#1415, #1413)

    /// The name's commit rule, both conjuncts: a keystroke that changes only whitespace writes nothing, and one that
    /// changes the name writes it trimmed — once.
    @Test("A name edit is written, trimmed, only when it changes the saved name")
    func aNameEditIsWrittenOnlyWhenItChangesTheSavedName() {
        let collection = Collection(name: "Cuban Missile Crisis")
        #expect(!CollectionEditorCommit.name("Cuban Missile Crisis ", to: collection),
                "A keystroke adding only a trailing space was written")
        #expect(collection.name == "Cuban Missile Crisis")
        #expect(CollectionEditorCommit.name(" Cuban Missile Crisis, 1962 ", to: collection),
                "A keystroke that changed the name was not written")
        #expect(collection.name == "Cuban Missile Crisis, 1962", "The name was written as \"\(collection.name)\"")
        #expect(!CollectionEditorCommit.name("Cuban Missile Crisis, 1962", to: collection),
                "The same name was written a second time")
    }

    /// The rule the description, subtitle and author line commit through (#1413): trimmed, `nil` when nothing is left,
    /// and nothing at all when the field says what is saved — including a value another writer saved UNtrimmed, which
    /// the editor must not rewrite trimmed under them.
    @Test("An optional text is written trimmed, nil when blank, and only when it changes what is saved")
    func anOptionalTextIsWrittenOnlyWhenItChanges() {
        let collection = Collection(name: "Cuban Missile Crisis")
        #expect(!CollectionEditorCommit.text("   ", to: \.subtitle, of: collection),
                "A blank field over no subtitle was written")
        #expect(collection.subtitle == nil)
        #expect(CollectionEditorCommit.text(" Draft ", to: \.subtitle, of: collection), "A new subtitle was not written")
        #expect(collection.subtitle == "Draft", "The subtitle was written as \(String(describing: collection.subtitle))")
        #expect(!CollectionEditorCommit.text("Draft ", to: \.subtitle, of: collection),
                "A keystroke adding only a trailing space was written")

        collection.subtitle = "Draft "
        #expect(!CollectionEditorCommit.text("Draft", to: \.subtitle, of: collection),
                "A field agreeing with another writer's untrimmed subtitle wrote over it")
        #expect(collection.subtitle == "Draft ", "Another writer's subtitle was rewritten trimmed")

        #expect(CollectionEditorCommit.text("", to: \.subtitle, of: collection), "Clearing the field was not written")
        #expect(collection.subtitle == nil, "A cleared subtitle was saved as \(String(describing: collection.subtitle))")
    }

    /// The flag and smart-link rules: a write only on a change, so setting a toggle to the value the model already
    /// holds writes nothing.
    @Test("A toggle or the smart link is written only when it changes")
    func aFlagOrLinkIsWrittenOnlyWhenItChanges() {
        let collection = Collection(name: "Cuban Missile Crisis")
        #expect(!CollectionEditorCommit.flag(false, to: \.includeColophon, of: collection),
                "An unchanged flag was written")
        #expect(CollectionEditorCommit.flag(true, to: \.includeColophon, of: collection),
                "A changed flag was not written")
        #expect(collection.includeColophon)

        let search = UUID()
        #expect(CollectionEditorCommit.savedSearch(search, to: collection), "Linking a saved search was not written")
        #expect(collection.savedSearchId == search)
        #expect(!CollectionEditorCommit.savedSearch(search, to: collection), "The same link was written a second time")
        #expect(CollectionEditorCommit.savedSearch(nil, to: collection), "Unlinking was not written")
        #expect(collection.savedSearchId == nil)
    }

    // MARK: - The real editor, hosted

    /// The acceptance case one layer up: a rename made elsewhere reaches the REAL editor's name field — here the field
    /// on its Collection settings screen — and the editor's next edit, typed there into another field, is written
    /// without writing the name the editor opened with. Fails if the editor passes the modifier a binding it cannot
    /// write (`.constant(collectionName)`) or follows nothing. It cannot see an edit that writes every field the editor
    /// holds again (the pre-#1413 `saveLive()`): by then the editor has followed the rename, so its copy of the name IS
    /// the rename. `eachSettingsFieldWritesItsOwnProperty` catches that shape, through the smart link.
    @Test("A rename made elsewhere reaches the real editor's name field and survives its next edit")
    func aRenameMadeElsewhereSurvivesTheEditorsNextEdit() async throws {
        try await Self.withRealEditor(named: "Cuban Missile Crisis", pushed: true) { collection, editor, activeProject in
            try #require(await Self.settle { editor.title == "Cuban Missile Crisis" },
                         "The hosted editor never showed its title (read \(editor.title ?? "nil")), so it is not on screen")
            collection.name = "Berlin Crisis"
            try #require(await Self.settle { editor.title == "Berlin Crisis" },
                         "The editor's title never read the rename, so no pass is known to have seen it")

            try #require(await editor.openSettings(),
                         "Collection settings did not open over the editor; the bar reads \(editor.title ?? "nil")")
            let name = try #require(editor.textField(placeholder: "Collection Name"),
                                    "Collection settings shows no name field")
            #expect(name.text == "Berlin Crisis",
                    "The editor's name field reads \"\(name.text ?? "")\", not the rename made elsewhere")

            let subtitle = try #require(editor.textField(placeholder: "Subtitle (title page)"),
                                        "Collection settings shows no subtitle field")
            try #require(editor.type("Draft", into: subtitle), "The subtitle field would not take focus")
            try #require(await Self.settle { collection.projectIds.contains(activeProject) },
                         "The editor never recorded the subtitle edit, so what its commit writes was not tested")
            #expect(collection.subtitle == "Draft",
                    "The subtitle typed in the editor reads \(String(describing: collection.subtitle))")
            #expect(collection.name == "Berlin Crisis",
                    "The editor's next edit wrote \"\(collection.name)\" over the rename")
        }
    }

    /// Following a rename in the REAL editor writes nothing: the other writer's note survives, and the editor does not
    /// tag the collection into this device's active project. Fails if the editor's body saves on every change to its
    /// name field again — the `.onChange(of: collectionName) { saveLive() }` #1359 removed, and the shape every
    /// `onChange` save #1415 removed had — which the modifier-only tests above cannot see because they build their own
    /// call.
    @Test("Following a rename in the real editor writes nothing back")
    func followingARenameInTheEditorWritesNothingBack() async throws {
        try await Self.withRealEditor(named: "Cuban Missile Crisis", note: "The editor's note") {
            collection, editor, activeProject in
            try #require(await Self.settle { editor.title == "Cuban Missile Crisis" },
                         "The hosted editor never showed its title (read \(editor.title ?? "nil")), so it is not on screen")
            // Another writer changes the name and the note together, as one iCloud import would.
            collection.name = "Berlin Crisis"
            collection.note = "Their note"
            try #require(await Self.settle { editor.title == "Berlin Crisis" },
                         "The editor's title never read the rename, so it was never followed")
            // The marker: the bar shows a SECOND rename, so the pass after the first follow — the one an echo save
            // would run in — has run.
            collection.name = "Berlin Crisis, 1961"
            try #require(await Self.settle { editor.title == "Berlin Crisis, 1961" },
                         "The editor's title never read the second rename, so no later pass is known to have run")
            #expect(collection.note == "Their note",
                    "Following the rename wrote the editor's note back: the note reads \"\(collection.note ?? "nil")\"")
            #expect(!collection.projectIds.contains(activeProject),
                    "Following the rename saved, tagging the collection into this device's active project")
        }
    }

    /// The editor follows the model twice over — its outline through `CollectionEntriesModelSync` (#1416), its field
    /// copies through `FrontMatterModelSync` (#1413) — and neither follow may save. One outside change, as one iCloud
    /// import brings it, adds a document, renames the collection and rewrites its description together. The REAL
    /// editor must list the document, title the rename and show the description on Collection settings; write none of
    /// them back; and its next edit there must write only the field edited, leaving the followed entry in the
    /// collection. Fails if the outline follows nothing (the row count), if the description is not followed (the
    /// settings field), or if either follow saves (the marker project, or the editor's own description written back).
    @Test("An entry, a rename and a description from one outside change reach the real editor, which writes none back (#1416, #1413)")
    func anOutsideEntryRenameAndDescriptionReachTheRealEditor() async throws {
        try await Self.withRealEditor(named: "Cuban Missile Crisis", note: "The editor's note", documents: ["d1"],
                                      pushed: true) { collection, editor, activeProject in
            let context = try #require(collection.modelContext, "The hosted collection is in no context")
            try #require(await Self.settle { editor.title == "Cuban Missile Crisis" },
                         "The hosted editor never showed its title (read \(editor.title ?? "nil")), so it is not on screen")
            try #require(await Self.settle { editor.formRowCount > 0 },
                         "The hosted editor never listed a row, so it is not on screen")
            // Let the first layout finish before taking the count the append must move.
            try? await Task.sleep(for: .milliseconds(300))
            let rowsBefore = editor.formRowCount

            // One outside change: the Add to Collection picker's append, a rename and a new description, together.
            let added = CollectionDocumentDiscovery.appendToCollection(
                documentId: "d2", volumeId: "frus1961-63v11", collection: collection, modelContext: context)
            collection.name = "Berlin Crisis"
            collection.note = "Their note"
            try #require(await Self.settle { editor.title == "Berlin Crisis" },
                         "The editor's title never read the rename, so it was never followed")
            #expect(await Self.settle { editor.formRowCount == rowsBefore + 1 }, """
                The editor lists \(editor.formRowCount) rows after a document was added with the rename \
                (\(rowsBefore) before): its outline did not follow the entry
                """)
            // The marker: a SECOND rename, so the pass after both follows — the one an echo save would run in — has run.
            collection.name = "Berlin Crisis, 1961"
            try #require(await Self.settle { editor.title == "Berlin Crisis, 1961" },
                         "The editor's title never read the second rename, so no later pass is known to have run")
            #expect(collection.note == "Their note",
                    "A follow wrote the editor's description back: it reads \"\(collection.note ?? "nil")\"")
            #expect(!collection.projectIds.contains(activeProject),
                    "A follow saved, tagging the collection into this device's active project")

            // The reader's next edit, on the covered Collection settings screen.
            try #require(await editor.openSettings(),
                         "Collection settings did not open over the editor; the bar reads \(editor.title ?? "nil")")
            #expect(editor.textView(holding: "Their note") != nil,
                    "Collection settings does not show the description written elsewhere")
            let subtitle = try #require(editor.textField(placeholder: "Subtitle (title page)"),
                                        "Collection settings shows no subtitle field")
            try #require(editor.type("Draft", into: subtitle), "The subtitle field would not take focus")
            try #require(await Self.settle { collection.projectIds.contains(activeProject) },
                         "The editor never recorded the subtitle edit, so what its commit writes was not tested")
            #expect(collection.subtitle == "Draft",
                    "The subtitle typed in the editor reads \(String(describing: collection.subtitle))")
            #expect(collection.name == "Berlin Crisis, 1961",
                    "The editor's next edit wrote \"\(collection.name)\" over the rename")
            #expect(collection.note == "Their note",
                    "The editor's next edit wrote \"\(collection.note ?? "nil")\" over the description")
            let entryIds = Set((collection.documentEntries ?? []).map(\.id))
            #expect(entryIds.contains(added.id) && entryIds.count == 2,
                    "The collection holds \(entryIds.count) entries after the editor's edit, not the two it was given")
        }
    }

    // MARK: - Edits on the covered settings screen (#1415)

    /// On the compact layout Collection settings is PUSHED over the editor, and an editor itself pushed — as the
    /// Collections tab shows it — runs no `onChange` while it is covered. So an edit made there must reach the
    /// collection, and be saved, as it is made, not when the editor comes back: left by the Collections tab, or by the
    /// app being killed, the editor never does. Going back afterwards is the control that the typing reached the
    /// editor at all. Hosted pushed because hosting matters: see `RealEditorHost`.
    @Test("A name typed on the covered Collection settings screen is saved as it is typed (#1415)")
    func aNameTypedOnTheCoveredSettingsScreenIsSavedAsTyped() async throws {
        try await Self.withRealEditor(named: "", pushed: true) { collection, editor, _ in
            try #require(await editor.openSettings(),
                         "Collection settings did not open over the editor; the bar reads \(editor.title ?? "nil")")
            let field = try #require(editor.textField(placeholder: "Collection Name"),
                                     "Collection settings shows no name field")
            try #require(editor.type("Cuban Missile Crisis", into: field), "The name field would not take focus")
            #expect(await Self.settle { collection.name == "Cuban Missile Crisis" }, """
                The name typed in Collection settings had not reached the collection 5 s later, with the settings screen \
                still covering the editor: it reads "\(collection.name)". Left by the Collections tab, or by the app being \
                killed, the name is lost.
                """)
            #expect(collection.modelContext?.hasChanges == false,
                    "The typed name reached the collection but was not saved, so killing the app would lose it")

            try #require(await editor.goBack(), "Back did not leave Collection settings")
            #expect(await Self.settle { collection.name == "Cuban Missile Crisis" },
                    "Even back on the editor, the typed name never reached the collection: it reads \"\(collection.name)\"")
        }
    }

    /// The rest of the covered screen's text, field by field: each lands on ITS OWN property while the screen still
    /// covers the editor, is saved, and records the edit against the active project; and none of them writes a field
    /// it does not edit. The name cannot show that last part: the editor's copy of it is the saved name, so writing it
    /// again changes nothing. So once the editor is open, the collection is given a smart link from elsewhere — the
    /// one field the editor does not follow, so its copy stays `nil`. An edit that wrote every field the editor holds
    /// (#1413's `saveLive()` shape, moved into the commit) would write that `nil` over the link; each commit writing
    /// only its own field leaves it. The description starts non-empty, so its field is on screen without "Add a note".
    @Test("Each text field on the covered Collection settings screen writes its own property as it is typed (#1415)")
    func eachSettingsFieldWritesItsOwnProperty() async throws {
        try await Self.withRealEditor(named: "Cuban Missile Crisis", note: "Old note", pushed: true) {
            collection, editor, activeProject in
            try #require(await editor.openSettings(),
                         "Collection settings did not open over the editor; the bar reads \(editor.title ?? "nil")")
            // Set only now: the settings screen is up, so the editor has taken its copies, and its link is `nil`.
            let linkSetElsewhere = UUID()
            collection.savedSearchId = linkSetElsewhere
            let subtitle = try #require(editor.textField(placeholder: "Subtitle (title page)"),
                                        "Collection settings shows no subtitle field")
            try #require(editor.type("Draft", into: subtitle), "The subtitle field would not take focus")
            #expect(await Self.settle { collection.subtitle == "Draft" },
                    "The subtitle typed in covered settings reads \(String(describing: collection.subtitle))")

            // The marker project is in no `Project` row, so the author field's placeholder is the plain "Author".
            let author = try #require(editor.textField(placeholder: "Author"),
                                      "Collection settings shows no author-line field")
            try #require(editor.type("J. Smith", into: author), "The author-line field would not take focus")
            #expect(await Self.settle { collection.authorLine == "J. Smith" },
                    "The author line typed in covered settings reads \(String(describing: collection.authorLine))")

            let note = try #require(editor.textView(holding: "Old note"),
                                    "Collection settings shows no description holding the collection's note")
            try #require(editor.type(", revised", into: note), "The description would not take focus")
            #expect(await Self.settle { collection.note == "Old note, revised" },
                    "The description typed in covered settings reads \(String(describing: collection.note))")

            #expect(collection.name == "Cuban Missile Crisis",
                    "An edit to another field wrote the name as \"\(collection.name)\"")
            #expect(collection.savedSearchId == linkSetElsewhere, """
                An edit to another field wrote the editor's copy of the smart link over the one set elsewhere: it \
                reads \(collection.savedSearchId?.uuidString ?? "nil"). The editor writes every field it holds on an \
                edit again.
                """)
            #expect(collection.projectIds.contains(activeProject),
                    "The edits reached the collection without being recorded against the active project")
            #expect(collection.modelContext?.hasChanges == false,
                    "The edits reached the collection but were not saved, so killing the app would lose them")
        }
    }

    /// The wiring nothing else can reach. The unit tests type into the text fields and `CollectionEditorTitleTests`
    /// flips the colophon toggle; this pins the rest by reading `CollectionEditorView.swift`. Every binding of the
    /// editor's own field state handed to a control goes through `committing(`, so it is written as it is edited
    /// (#1415): outside the `FrontMatterModelSync` call, which follows the model and must never commit, no `$field`
    /// appears bare. And the smart-collection link is assigned only inside the function that commits it — however the
    /// assignment is spelled, `self.` included — and no control binds it at all. Whole-line comments are blanked first,
    /// so a comment quoting either shape can neither satisfy nor fail the scan.
    @Test("Every control bound to the editor's fields commits through its binding, and one function writes the link (#1415)")
    func everyEditorControlCommitsThroughItsBinding() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Collections/CollectionEditorView.swift")
        let code = try String(contentsOf: url, encoding: .utf8)
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces).hasPrefix("//") ? "" : String($0) }
            .joined(separator: "\n")
        let fields = ["collectionName", "collectionNote", "collectionSubtitle", "collectionAuthorLine",
                      "includeColophon", "includeProjectProvenance", "includeMethodAppendix"]

        // The follow's call, balanced from its opening parenthesis.
        let syncStart = try #require(code.range(of: ".modifier(FrontMatterModelSync("),
                                     "CollectionEditorView no longer applies FrontMatterModelSync")
        var depth = 0
        var syncEnd = syncStart.lowerBound
        for index in code[syncStart.lowerBound...].indices {
            if code[index] == "(" { depth += 1 }
            if code[index] == ")" { depth -= 1; if depth == 0 { syncEnd = code.index(after: index); break } }
        }
        let sync = syncStart.lowerBound..<syncEnd
        #expect(!sync.isEmpty && depth == 0, "The FrontMatterModelSync call never closes")

        var committed: Set<String> = []
        var bare: [String] = []
        for field in fields {
            for hit in code.ranges(of: "$\(field)") where !sync.contains(hit.lowerBound) {
                let line = code[..<hit.lowerBound].count { $0 == "\n" } + 1
                if code[..<hit.lowerBound].hasSuffix("committing(") {
                    committed.insert(field)
                } else {
                    bare.append("$\(field) at line \(line)")
                }
            }
            #expect(code[sync].contains("$\(field)"), "FrontMatterModelSync is not given $\(field) to follow")
        }
        #expect(bare.isEmpty, "A control is bound to the editor's own state without committing it: \(bare)")
        #expect(committed == Set(fields),
                "No control commits \(Set(fields).subtracting(committed).sorted()) — read \(committed.count) of \(fields.count)")

        // The function that commits the link: its body, balanced from its opening brace.
        let linkStart = try #require(code.range(of: "private func linkSavedSearch(_ id: UUID?) {"),
                                     "CollectionEditorView has no linkSavedSearch(_:) — moved or renamed?")
        var braces = 0
        var linkEnd = linkStart.upperBound
        for index in code[linkStart.lowerBound...].indices {
            if code[index] == "{" { braces += 1 }
            if code[index] == "}" { braces -= 1; if braces == 0 { linkEnd = code.index(after: index); break } }
        }
        let linkBody = linkStart.lowerBound..<linkEnd

        // Every assignment to the editor's copy of the link — `linkedSavedSearchId = …` or `self.linkedSavedSearchId =
        // …`, though not the `_linkedSavedSearchId` storage `init` seeds, nor a `==` — sits in that body. And no
        // control binds the copy: the link is in no `committing(`, so a `$linkedSavedSearchId` binding would set it
        // without committing it — the shape the Unlink button and both pickers had before #1415, which left the save
        // to an `onChange` a covered, pushed editor never ran.
        let assignment = try NSRegularExpression(pattern: #"(?<![\w$])linkedSavedSearchId\s*=(?!=)"#)
        let linkWrites = assignment.matches(in: code, range: NSRange(code.startIndex..., in: code))
            .compactMap { Range($0.range, in: code) }
        let strayLinkWrites = linkWrites.filter { !linkBody.contains($0.lowerBound) }
            .map { "line \(code[..<$0.lowerBound].count { $0 == "\n" } + 1)" }
        #expect(!linkWrites.isEmpty, "The scan found no assignment to linkedSavedSearchId at all — renamed?")
        #expect(strayLinkWrites.isEmpty,
                "The smart-collection link is assigned outside the function that commits it, at \(strayLinkWrites)")
        let linkBindings = code.ranges(of: "$linkedSavedSearchId")
            .map { "line \(code[..<$0.lowerBound].count { $0 == "\n" } + 1)" }
        #expect(linkBindings.isEmpty, "A control binds the editor's smart link, which nothing commits: \(linkBindings)")

        // …and that function commits it: it sets the field and records a write.
        let link = code[linkBody]
            .split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        #expect(link.contains("linkedSavedSearchId = id"), "linkSavedSearch(_:) does not set the editor's link")
        #expect(link.contains("if CollectionEditorCommit.savedSearch(id, to: collection) { recordEdit() }"),
                "linkSavedSearch(_:) does not commit the link to the collection: \(link)")
    }

    // MARK: - Edits made in a heading's Section defaults (#1413)

    /// Another writer — another iPad window or iCloud, and until L44 a heading's Section defaults sheet
    /// (`CollectionAttributesRows`) — writes the collection's description, subtitle and author line straight onto the
    /// model, untrimmed — and its colophon toggle beside them.
    /// The editor follows the toggle; before #1413 following it saved EVERY field the editor held, from the copies it
    /// took when it opened, so the three were put back as they were. Following must write nothing — the marker project
    /// stays out of `projectIds` too. The second rename is the positive signal that the pass after the follow, the one
    /// such a save ran in, has run.
    @Test("A description, subtitle and author line set in Section defaults survive a toggle in the same sheet (#1413)")
    func sectionDefaultsFieldsSurviveAToggleInTheSameSheet() async throws {
        try await Self.withRealEditor(named: "Cuban Missile Crisis") { collection, editor, activeProject in
            try #require(await Self.settle { editor.title == "Cuban Missile Crisis" },
                         "The hosted editor never showed its title (read \(editor.title ?? "nil")), so it is not on screen")
            collection.note = "A working note"
            collection.subtitle = "Draft"
            collection.authorLine = "J. Smith "
            collection.includeColophon = true
            collection.name = "Berlin Crisis"
            try #require(await Self.settle { editor.title == "Berlin Crisis" },
                         "The editor's title never read the rename, so no pass is known to have followed the toggle")
            collection.name = "Berlin Crisis, 1961"
            try #require(await Self.settle { editor.title == "Berlin Crisis, 1961" },
                         "The editor's title never read the second rename, so no later pass is known to have run")
            #expect(collection.note == "A working note",
                    "The toggle's follow wrote the editor's description back: it reads \(String(describing: collection.note))")
            #expect(collection.subtitle == "Draft",
                    "The toggle's follow wrote the editor's subtitle back: it reads \(String(describing: collection.subtitle))")
            #expect(collection.authorLine == "J. Smith ", """
                The toggle's follow rewrote the author line the sheet wrote: it reads \
                \(String(describing: collection.authorLine))
                """)
            #expect(collection.includeColophon, "The colophon turned on in the sheet was turned off again")
            #expect(!collection.projectIds.contains(activeProject),
                    "Following the toggle saved, tagging the collection into this device's active project")
        }
    }

    /// The editor's own Subtitle field — on the compact layout, the covered settings screen — reads a subtitle set in
    /// Section defaults, and the reader's next edit there builds on it rather than on the copy the editor opened with.
    @Test("Collection settings shows a subtitle set in Section defaults, and the next edit there carries it (#1413)")
    func settingsShowsASubtitleSetInSectionDefaults() async throws {
        try await Self.withRealEditor(named: "Cuban Missile Crisis", pushed: true) { collection, editor, _ in
            try #require(await Self.settle { editor.title == "Cuban Missile Crisis" },
                         "The hosted editor never showed its title (read \(editor.title ?? "nil")), so it is not on screen")
            collection.subtitle = "Draft"
            collection.name = "Berlin Crisis"
            try #require(await Self.settle { editor.title == "Berlin Crisis" },
                         "The editor's title never read the rename, so no pass is known to have seen the subtitle")
            try #require(await editor.openSettings(),
                         "Collection settings did not open over the editor; the bar reads \(editor.title ?? "nil")")
            let field = try #require(editor.textField(placeholder: "Subtitle (title page)"),
                                     "Collection settings shows no subtitle field")
            #expect(field.text == "Draft", """
                Collection settings' Subtitle reads "\(field.text ?? "")", not the subtitle set in Section defaults: the \
                editor still holds the copy it opened with.
                """)
            try #require(editor.type(", revised", into: field), "The subtitle field would not take focus")
            #expect(await Self.settle { collection.subtitle == "Draft, revised" }, """
                The subtitle edited in Collection settings reads \(String(describing: collection.subtitle)), not \
                "Draft, revised"
                """)
        }
    }

    /// A control on the defect, and the guard on its fix. Section defaults writes as the reader types, so a subtitle
    /// can reach the model ending in the space just typed. Following it must not save it back trimmed, or the space
    /// disappears under the reader's cursor in the sheet. The pre-#1413 editor followed nothing and passes; an editor
    /// that followed the field and then saved on the field's change, as its flags did, fails.
    @Test("A subtitle written untrimmed in Section defaults is not trimmed back by the editor (#1413)")
    func anUntrimmedSubtitleIsNotTrimmedBack() async throws {
        try await Self.withRealEditor(named: "Cuban Missile Crisis") { collection, editor, activeProject in
            try #require(await Self.settle { editor.title == "Cuban Missile Crisis" },
                         "The hosted editor never showed its title (read \(editor.title ?? "nil")), so it is not on screen")
            collection.subtitle = "Draft "
            collection.name = "Berlin Crisis"
            try #require(await Self.settle { editor.title == "Berlin Crisis" },
                         "The editor's title never read the rename, so no pass is known to have seen the subtitle")
            collection.name = "Berlin Crisis, 1961"
            try #require(await Self.settle { editor.title == "Berlin Crisis, 1961" },
                         "The editor's title never read the second rename, so no later pass is known to have run")
            #expect(collection.subtitle == "Draft ",
                    "The editor wrote the subtitle back as \(String(describing: collection.subtitle))")
            #expect(!collection.projectIds.contains(activeProject),
                    "Following the subtitle saved, tagging the collection into this device's active project")
        }
    }

    // MARK: - The new-collection session

    /// The rule `NewCollectionSession` applies when the editor is dismissed, and its two guards: nothing happens
    /// before the editor has inserted the collection (the copies its repeated `init` builds and throws away), and
    /// nothing happens twice (Back reports itself through `onChange` AND `onDisappear`).
    @Test("A new collection's session ends once, and only after it begins")
    func aNewCollectionSessionEndsOnceAndOnlyAfterItBegins() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        let stray = Collection(name: "")
        stray.note = "A note, so the collection would be kept and named"
        let straySession = NewCollectionSession(collection: stray)
        straySession.end()
        #expect(stray.name.isEmpty, "A session the editor never began named its collection \"\(stray.name)\"")

        let untouched = Collection(name: "")
        context.insert(untouched)
        let untouchedSession = NewCollectionSession(collection: untouched)
        untouchedSession.begin(in: context)
        untouchedSession.end()
        #expect(try !context.fetch(FetchDescriptor<Collection>()).contains { $0.id == untouched.id },
                "An untouched new collection outlived its editor")

        let kept = Collection(name: "")
        context.insert(kept)
        let keptSession = NewCollectionSession(collection: kept)
        keptSession.begin(in: context)
        kept.subtitle = "A subtitle"
        keptSession.end()
        #expect(kept.name == "Untitled Collection", "A kept, unnamed collection was named \"\(kept.name)\"")
        kept.name = ""
        keptSession.end()
        #expect(kept.name.isEmpty, "The session ended twice: the second end named the collection again")
        withExtendedLifetime(container) {}
    }

    /// The backstop: a pushed editor taken off the stack while a screen it pushed covers it gets no view event, and
    /// its session ends when the editor's state lets it go. `CollectionEditorTitleTests` drives that route on an
    /// iPhone; this pins the mechanism.
    @Test("A session the editor never ended ends when it is released")
    func aSessionNeverEndedEndsWhenReleased() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let kept = Collection(name: "")
        context.insert(kept)
        do {
            let session = NewCollectionSession(collection: kept)
            session.begin(in: context)
            kept.subtitle = "A subtitle"
        }
        #expect(await Self.settle { kept.name == "Untitled Collection" },
                "Releasing a session the editor never ended left its collection named \"\(kept.name)\"")
        withExtendedLifetime(container) {}
    }

    /// The tab switch (#1359 review, round 2). A tab switch does not end the session, so while the editor waits in the
    /// Collections tab the collection can gain an entry somewhere else — a document's Add to Collection picker lists
    /// it — and the editor's own outline, loaded once, never hears of it. "Untouched" must be read from the model:
    /// judged from the editor's outline, this collection was deleted at Back and its new entry left pointing at nothing.
    /// The entry is added through `CollectionDocumentDiscovery.appendToCollection`, the call the picker makes.
    @Test("A new collection that gained an entry somewhere else is kept, and named")
    func aNewCollectionThatGainedAnEntryElsewhereIsKept() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "")
        context.insert(collection)
        let session = NewCollectionSession(collection: collection)
        session.begin(in: context)

        let entry = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d164", volumeId: "frus1961-63v11", collection: collection, modelContext: context)
        session.end()

        #expect(try context.fetch(FetchDescriptor<Collection>()).contains { $0.id == collection.id }, """
            A new collection that gained a document from another tab was discarded as untouched when its editor was \
            dismissed: the rule read the editor's outline, not the model.
            """)
        #expect(collection.name == "Untitled Collection",
                "The kept, unnamed collection was named \"\(collection.name)\"")
        #expect(entry.collection?.id == collection.id, "The entry added from another tab lost its collection")
        withExtendedLifetime(container) {}
    }

    /// The other side of reading the model: an entry the context has deleted is not content. Added and removed again
    /// before the editor goes, it leaves the collection as untouched as the editor's outline says it is. Measured: until
    /// the context saves, `documentEntries` still lists the deleted entry, so a rule that asked only whether it was
    /// empty kept this collection.
    @Test("An entry added and removed again leaves a new collection untouched")
    func anEntryAddedAndRemovedAgainLeavesItUntouched() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "")
        context.insert(collection)
        let session = NewCollectionSession(collection: collection)
        session.begin(in: context)

        let entry = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d164", volumeId: "frus1961-63v11", collection: collection, modelContext: context)
        context.delete(entry)
        // The rule's `isDeleted` filter exists because, until the context saves, the relationship still lists the
        // deleted entry. Pin that precondition: if SwiftData ever drops it at `delete`, this test would otherwise
        // pass against the plain-`isEmpty` rule without saying so.
        #expect(collection.documentEntries?.contains { $0.id == entry.id } == true,
                "the deleted entry has left documentEntries before a save, so this fixture no longer tests the isDeleted filter")
        session.end()

        #expect(try !context.fetch(FetchDescriptor<Collection>()).contains { $0.id == collection.id }, """
            A new collection whose only entry was removed again outlived its editor, named "\(collection.name)": \
            the rule counted an entry the context had deleted.
            """)
        withExtendedLifetime(container) {}
    }

    // MARK: - Fixtures

    /// Containers whose host outlived its window, and every container a test typed into (see `withRealEditor`). Kept
    /// for the life of the process, because releasing one resets its context and destroys its models, and a surviving
    /// view that then read `collection.name` would stop the test host with "This model instance was destroyed by
    /// calling ModelContext.reset" — which is how the first run of this suite ended, and why teardown is ordered below.
    private static var parkedContainers: [ModelContainer] = []

    /// Hosts the modifier over a saved collection named `name` — the state an open editor's collection is in — runs
    /// `body`, then takes the host down BEFORE the container goes, and waits for it to deallocate so no view is left
    /// observing a model the container's release is about to destroy.
    private static func withHostedEditor(
        named name: String,
        _ body: @MainActor (Collection, EditorFieldsHost) async throws -> Void
    ) async throws {
        let container = try ModelContainer.makeTestContainer()
        let collection = Collection(name: name)
        container.mainContext.insert(collection)
        try container.mainContext.save()
        let editor = try EditorFieldsHost(collection: collection)

        var failure: (any Error)?
        do { try await body(collection, editor) } catch { failure = error }
        if !(await editor.close()) {
            parkedContainers.append(container)
            Issue.record("The hosted view outlived its window; its container is kept so its models stay valid")
        }
        withExtendedLifetime(container) {}
        if let failure { throw failure }
    }

    /// Hosts the REAL `CollectionEditorView` over a saved collection named `name`, with a fresh `AppState` whose
    /// active project is a marker: the editor's save adds the active project to the collection, so the marker
    /// appearing in `projectIds` is the positive signal that the editor saved. Takes the host down before the
    /// container goes, and restores the active project the test host had. `pushed` hosts the editor as the Collections
    /// tab does — pushed, at a compact width, so its Collection settings is pushed over it (`RealEditorHost`).
    /// `documents` become the collection's entries before the editor opens, through the editors' own append.
    private static func withRealEditor(
        named name: String,
        note: String? = nil,
        documents: [String] = [],
        pushed: Bool = false,
        _ body: @MainActor (Collection, RealEditorHost, UUID) async throws -> Void
    ) async throws {
        let container = try ModelContainer.makeTestContainer()
        let collection = Collection(name: name)
        collection.note = note
        container.mainContext.insert(collection)
        var outline: [CollectionEntry] = []
        CollectionDocumentDiscovery.appendEntries(documents.map { (documentId: $0, volumeId: "frus1961-63v11") },
                                                  collection: collection, sortedEntries: &outline,
                                                  modelContext: container.mainContext)
        try container.mainContext.save()
        let appState = AppState()
        let previousProject = appState.activeProjectId
        let activeProject = UUID()
        appState.activeProjectId = activeProject
        let editor = try RealEditorHost(collection: collection, container: container, appState: appState,
                                        pushed: pushed)

        var failure: (any Error)?
        do { try await body(collection, editor, activeProject) } catch { failure = error }
        if !(await editor.close()) {
            parkedContainers.append(container)
            Issue.record("The hosted editor outlived its window; its container is kept so its models stay valid")
        } else if pushed {
            // A pushed host is one a test types into, and a view can outlive the hosting controller there. Three runs
            // of this suite — two on the pre-#1415 editor, one on a mutant — lost the test host in the test AFTER a
            // typing test, after `close()` had seen the controller go. Only the mutant run's log carries the cause,
            // "This model instance was destroyed by calling ModelContext.reset"; the other two logs show only
            // xcodebuild relaunching the host at the same point, and none of the three left a crash report, so theirs
            // is inferred from the place, not observed. So a typing test's container is kept for the life of the
            // process.
            parkedContainers.append(container)
        }
        appState.activeProjectId = previousProject
        withExtendedLifetime(container) {}
        if let failure { throw failure }
    }

    /// Pumps the main run loop until `condition` holds or `timeout` passes, and reports whether it held.
    private static func settle(timeout: Duration = .seconds(5), until condition: () -> Bool) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while clock.now < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }
    #endif
}

#if os(iOS)
/// Stands in for `CollectionEditorView`'s `@State` fields and hosts `FrontMatterModelSync` — the modifier the editor
/// applies — over bindings into them, in a window of the test host's own scene. `@Observable`, so a change to a field
/// re-renders the host the way a change to the editor's `@State` re-renders the editor.
@MainActor
@Observable
private final class EditorFieldsHost {
    /// The name field.
    var name: String
    /// The description (note) field.
    var note: String
    /// The subtitle field.
    var subtitle: String
    /// The author-line field.
    var authorLine: String
    /// The colophon toggle — the marker the tests use as a positive signal.
    var includeColophon: Bool
    /// The project-provenance toggle.
    var includeProjectProvenance: Bool
    /// The method-appendix toggle.
    var includeMethodAppendix: Bool
    /// The window hosting the modifier; `nil` once closed.
    @ObservationIgnored private var window: UIWindow?

    /// Seeds the fields from `collection`, as the editor's `init` does, and hosts the modifier in a visible window.
    init(collection: Collection) throws {
        name = collection.name
        note = collection.note ?? ""
        subtitle = collection.subtitle ?? ""
        authorLine = collection.authorLine ?? ""
        includeColophon = collection.includeColophon
        includeProjectProvenance = collection.includeProjectProvenance
        includeMethodAppendix = collection.includeMethodAppendix
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to host the modifier in")
        let sync = FrontMatterModelSync(
            collectionName: Binding(get: { self.name }, set: { self.name = $0 }),
            collectionNote: Binding(get: { self.note }, set: { self.note = $0 }),
            collectionSubtitle: Binding(get: { self.subtitle }, set: { self.subtitle = $0 }),
            collectionAuthorLine: Binding(get: { self.authorLine }, set: { self.authorLine = $0 }),
            includeColophon: Binding(get: { self.includeColophon }, set: { self.includeColophon = $0 }),
            includeProjectProvenance: Binding(get: { self.includeProjectProvenance },
                                              set: { self.includeProjectProvenance = $0 }),
            includeMethodAppendix: Binding(get: { self.includeMethodAppendix },
                                           set: { self.includeMethodAppendix = $0 }),
            collection: collection)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Color.clear.modifier(sync))
        window.isHidden = false
        window.layoutIfNeeded()
        self.window = window
    }

    /// The field that shows `text`.
    func field(_ text: CollectionEditorNamingTests.OptionalText) -> String {
        switch text {
        case .note: note
        case .subtitle: subtitle
        case .authorLine: authorLine
        }
    }

    /// Sets the field that shows `text`, as the reader's typing does.
    func setField(_ text: CollectionEditorNamingTests.OptionalText, to value: String) {
        switch text {
        case .note: note = value
        case .subtitle: subtitle = value
        case .authorLine: authorLine = value
        }
    }

    /// Takes the window down and waits for the hosting controller to deallocate, so one test's view cannot answer
    /// another's model writes or outlive its container. Returns whether it went.
    func close() async -> Bool {
        weak let controller = window?.rootViewController
        window?.isHidden = true
        window?.rootViewController = nil
        window = nil
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(2))
        while controller != nil, clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(10))
        }
        return controller == nil
    }
}

/// Hosts the REAL `CollectionEditorView` in a window of the test host's scene, with a real `AppState` and the
/// collection's container — by default in its sheet presentation, which brings its own navigation stack.
///
/// With `pushed`, it is hosted the way the Collections tab shows it instead: PUSHED onto a navigation stack
/// (`PushedEditorRoot`, the `.navigationDestination` + `.pushed` pair `CollectionListView` uses), at a compact width
/// whatever the test host's device. So it draws the iPhone layout, and its Collection settings row pushes the settings
/// screen over it — the state #1415 is about. The distinction is measured, not assumed: an editor at the ROOT of its
/// stack (the sheet presentation) went on running `onChange` under the pushed settings screen, so the pre-#1415
/// editor saved a name typed there at once and a test hosted that way passed on it. The host can open that screen,
/// type into its fields and go back, through UIKit: the list's own delegate calls for a row tap, `insertText` for the
/// keyboard, and the navigation controller's pop for Back.
@MainActor
private final class RealEditorHost {
    /// The window hosting the editor; `nil` once closed.
    private var window: UIWindow?

    /// Hosts the editor over `collection`, which `container` holds — pushed at a compact width when `pushed` is set.
    init(collection: Collection, container: ModelContainer, appState: AppState, pushed: Bool = false) throws {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to host the editor in")
        let presented = pushed
            ? AnyView(PushedEditorRoot(collection: collection).environment(\.horizontalSizeClass, .compact))
            : AnyView(CollectionEditorView(collection: collection))
        let editor = presented
            .environment(appState)
            .modelContainer(container)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: editor)
        window.isHidden = false
        window.layoutIfNeeded()
        self.window = window
    }

    /// The editor's navigation-bar title, as UIKit shows it — once a screen is pushed over the editor, that screen's.
    var title: String? {
        window.flatMap { Self.navigationBarTitle(in: $0) }
    }

    private static func navigationBarTitle(in view: UIView) -> String? {
        if let bar = view as? UINavigationBar, let title = bar.topItem?.title { return title }
        for subview in view.subviews {
            if let title = navigationBarTitle(in: subview) { return title }
        }
        return nil
    }

    /// How many rows the editor's form lists, over every section — the outline's rows among them. A SwiftUI `Form` is a
    /// `UICollectionView` on iOS, so this reads UIKit's own count of what it was given to draw.
    var formRowCount: Int {
        guard let window else { return 0 }
        return Self.collectionViews(in: window).reduce(0) { total, view in
            total + (0..<view.numberOfSections).reduce(0) { $0 + view.numberOfItems(inSection: $1) }
        }
    }

    private static func collectionViews(in view: UIView) -> [UICollectionView] {
        var found: [UICollectionView] = []
        if let collectionView = view as? UICollectionView { found.append(collectionView) }
        for subview in view.subviews { found += collectionViews(in: subview) }
        return found
    }

    /// Opens Collection settings the way a tap on its row does, on the compact layout: the row is the first in the
    /// editor's list, and the host makes the calls UIKit makes for a tap — should-select, select, did-select, then
    /// the primary action — through the list's own delegate, once any push that brought the editor has finished.
    /// Returns whether the settings screen came up: its title in the bar, its push finished, and its name field drawn.
    /// The bar's title alone is not enough — it changes when the push begins, before the screen's rows exist, and a
    /// full unit run under load once read no name field straight after it
    /// (`aRenameMadeElsewhereSurvivesTheEditorsNextEdit`, at the merge of #1416 with #1415 / #1413).
    func openSettings() async -> Bool {
        guard let window else { return false }
        let row = IndexPath(item: 0, section: 0)
        let ready = await Self.settle {
            Self.navigationController(from: window.rootViewController)?.transitionCoordinator == nil
                && Self.all(UICollectionView.self, in: window).first.map {
                    $0.numberOfSections > 0 && $0.numberOfItems(inSection: 0) > 0
                } ?? false
        }
        guard ready, let list = Self.all(UICollectionView.self, in: window).first,
              let delegate = list.delegate else { return false }
        if delegate.collectionView?(list, shouldSelectItemAt: row) ?? true {
            list.selectItem(at: row, animated: false, scrollPosition: [])
            delegate.collectionView?(list, didSelectItemAt: row)
        }
        delegate.collectionView?(list, performPrimaryActionForItemAt: row)
        return await Self.settle {
            self.title == "Collection settings"
                && Self.navigationController(from: window.rootViewController)?.transitionCoordinator == nil
                && self.textField(placeholder: "Collection Name") != nil
        }
    }

    /// The text field anywhere in the window whose placeholder is `placeholder`.
    func textField(placeholder: String) -> UITextField? {
        window.flatMap { Self.all(UITextField.self, in: $0).first { $0.placeholder == placeholder } }
    }

    /// Types `text` at the end of `field`, as the keyboard does. Returns whether the field took focus.
    func type(_ text: String, into field: UITextField) -> Bool {
        window?.makeKey()
        guard field.becomeFirstResponder() else { return false }
        field.selectedTextRange = field.textRange(from: field.endOfDocument, to: field.endOfDocument)
        field.insertText(text)
        return true
    }

    /// The multi-line text view anywhere in the window whose text is `text` — a `TextField(axis: .vertical)` is drawn
    /// by one, as the collection's description is.
    func textView(holding text: String) -> UITextView? {
        window.flatMap { Self.all(UITextView.self, in: $0).first { $0.text == text } }
    }

    /// Types `text` at the end of `textView`, as the keyboard does. Returns whether the view took focus.
    func type(_ text: String, into textView: UITextView) -> Bool {
        window?.makeKey()
        guard textView.becomeFirstResponder() else { return false }
        textView.selectedRange = NSRange(location: (textView.text as NSString).length, length: 0)
        textView.insertText(text)
        return true
    }

    /// Goes back from the screen pushed over the editor, as its Back button does. Returns whether the editor's own
    /// title came back.
    func goBack() async -> Bool {
        guard let window, let stack = Self.navigationController(from: window.rootViewController) else { return false }
        stack.popViewController(animated: false)
        return await Self.settle { self.title != nil && self.title != "Collection settings" }
    }

    /// Every `View` in `view`'s tree, `view` included, outermost first.
    private static func all<View: UIView>(_ type: View.Type, in view: UIView) -> [View] {
        var found: [View] = []
        if let match = view as? View { found.append(match) }
        for subview in view.subviews { found += all(type, in: subview) }
        return found
    }

    /// The first navigation controller at or under `controller`, following children and then presentations.
    private static func navigationController(from controller: UIViewController?) -> UINavigationController? {
        guard let controller else { return nil }
        if let stack = controller as? UINavigationController { return stack }
        for child in controller.children {
            if let stack = navigationController(from: child) { return stack }
        }
        return navigationController(from: controller.presentedViewController)
    }

    /// Pumps the main run loop until `condition` holds or 5 s pass, and reports whether it held.
    private static func settle(until condition: () -> Bool) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(5))
        while clock.now < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }

    /// Ends any editing a test began (so no field typed into is left first responder), takes the window down, and
    /// waits for the hosting controller to deallocate. Returns whether it went.
    func close() async -> Bool {
        weak let controller = window?.rootViewController
        window?.endEditing(true)
        window?.isHidden = true
        window?.rootViewController = nil
        window = nil
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(2))
        while controller != nil, clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(10))
        }
        return controller == nil
    }
}

/// A navigation stack that pushes `CollectionEditorView` over its root as soon as it appears, with the `.pushed`
/// presentation — how `CollectionListView` shows the editor on iOS (`.navigationDestination(isPresented:)`).
private struct PushedEditorRoot: View {
    /// The collection the pushed editor edits.
    let collection: Collection
    /// Whether the editor is pushed; set once the stack has appeared.
    @State private var showsEditor = false

    var body: some View {
        NavigationStack {
            Color.clear
                .navigationTitle("Collections")
                .navigationDestination(isPresented: $showsEditor) {
                    CollectionEditorView(collection: collection, presentationStyle: .pushed)
                }
                .task { showsEditor = true }
        }
    }
}
#endif

// MARK: - CollectionEntryOrderingTests (#1416)

/// An open collection editor loads its outline once, and other writers add to the same collection while it is open:
/// a document's Add to Collection picker on another tab, another iPad window, iCloud (#1416). Before #1416 the outline
/// never heard of such an entry — the editor did not show it and an export made from it left it out — and the
/// editor's next append took `sortedEntries.count` as its position, the number the picker had just given away as
/// `max + 1`, so the two shared a position.
///
/// The rules are ``CollectionEntryOrdering``'s and the follow is ``CollectionEntriesModelSync``; the tests call the
/// append functions the picker and the editors call, host the modifier and the REAL iOS editor in a window of the test
/// host's scene, and read the Mac pane's wiring — which no test target hosts — from its source.
///
/// Version history:
///   1.0 — #1416: initial implementation
///   1.1 — #1416 review, round 1: the follow hosted over a move (the one change a count- or set-keyed follow misses)
///          and over a delete; the real editor opened over an unsaved delete; the editors' scan counts every numbering
///          function, bans any position they assign themselves, and reads how they seed the outline
@Suite("An open collection editor follows entries added elsewhere, and no two appends share a position (#1416)",
       .serialized)
@MainActor
struct CollectionEntryOrderingTests {

    // MARK: Positions

    /// One fixture per operand: nothing anywhere; the model ahead of the outline (the picker's append, which the
    /// outline has not followed); a gap the model holds that a count cannot see; and the outline ahead of the model.
    @Test("A new entry's position is one past the highest in the model or the outline, never a count")
    func aPositionIsOnePastTheHighest() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        let empty = Collection(name: "Empty")
        context.insert(empty)
        #expect(CollectionEntryOrdering.nextSortOrder(in: empty, outline: []) == 0)

        let (collection, outline) = try Self.openCollection(["d1", "d2"], in: context)
        CollectionDocumentDiscovery.appendToCollection(documentId: "d3", volumeId: Self.volume,
                                                       collection: collection, modelContext: context)
        #expect(CollectionEntryOrdering.nextSortOrder(in: collection, outline: outline) == 3,
                "The picker's entry holds position 2, which the outline's count of 2 gives away again")

        let (gapped, gappedOutline) = try Self.openCollection(["d1", "d2"], in: context)
        gappedOutline[1].sortOrder = 5
        #expect(CollectionEntryOrdering.nextSortOrder(in: gapped, outline: gappedOutline) == 6)

        let (behind, behindOutline) = try Self.openCollection(["d1"], in: context)
        let unfollowed = CollectionEntry(collectionId: behind.id, documentId: "d9", volumeId: Self.volume, sortOrder: 9)
        #expect(CollectionEntryOrdering.nextSortOrder(in: behind, outline: behindOutline + [unfollowed]) == 10,
                "An entry the outline holds beyond the model's highest position was not counted")
        withExtendedLifetime(container) {}
    }

    /// The collision itself, through the two calls that made it: the picker appends a document while the editor is
    /// open, then the editor's Add Documents appends one. Then the other order, which never collided.
    @Test("An editor's Add Documents after the picker's Add to Collection takes a position of its own")
    func documentAppendsNeverSharePositions() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, opened) = try Self.openCollection(["d1", "d2"], in: context)
        var outline = opened

        let picked = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d3", volumeId: Self.volume, collection: collection, modelContext: context)
        CollectionDocumentDiscovery.appendEntries([(documentId: "d4", volumeId: Self.volume)],
                                                  collection: collection, sortedEntries: &outline,
                                                  modelContext: context)
        let added = try #require(outline.last)
        #expect(added.sortOrder > picked.sortOrder,
                "The editor's d4 took position \(added.sortOrder); the picker's d3 holds \(picked.sortOrder)")
        Self.expectDistinctPositions(in: collection)

        let pickedAfter = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d5", volumeId: Self.volume, collection: collection, modelContext: context)
        #expect(pickedAfter.sortOrder > added.sortOrder)
        Self.expectDistinctPositions(in: collection)
        withExtendedLifetime(container) {}
    }

    /// The excerpt pair: a highlight added to the collection from its document while the editor is open, then an
    /// excerpt inserted from the editor (Add Highlighted Passages, or the entry inspector's Insert as Excerpt).
    @Test("An editor's excerpt after an excerpt added elsewhere takes a position of its own")
    func excerptAppendsNeverSharePositions() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, opened) = try Self.openCollection(["d1", "d2"], in: context)
        var outline = opened

        let elsewhere = CollectionExcerpts.appendToCollection(Self.capture("d1"), collection: collection,
                                                              modelContext: context)
        CollectionExcerpts.append([Self.capture("d2")], to: collection, sortedEntries: &outline,
                                  modelContext: context)
        let inserted = try #require(outline.last)
        #expect(inserted.sortOrder > elsewhere.sortOrder,
                "The editor's excerpt took position \(inserted.sortOrder); the other holds \(elsewhere.sortOrder)")
        Self.expectDistinctPositions(in: collection)
        withExtendedLifetime(container) {}
    }

    /// A section heading and a note block — both editors' Add Section Heading and Add Note Block — after the picker.
    /// This pins `appendBlock`'s OWN contract: the position it hands out, and the outline it appends to. Both editors
    /// renumber straight after it (`reindexEntries()`), which overwrites that position, so in the product the guard for
    /// this sequence is ``renumberingLeavesNoSharedPosition()``; this one keeps a caller that did not renumber from
    /// taking a count again.
    @Test("A heading or a note block added after an outside append takes a position of its own")
    func blockAppendsNeverSharePositions() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, opened) = try Self.openCollection(["d1", "d2"], in: context)
        var outline = opened

        let picked = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d3", volumeId: Self.volume, collection: collection, modelContext: context)
        // `nil` only for a smart collection (#1619); this one is not.
        let addedHeading = CollectionEntryOrdering.appendBlock(kind: .heading, to: collection, outline: &outline,
                                                               modelContext: context)
        let addedNote = CollectionEntryOrdering.appendBlock(kind: .prose, to: collection, outline: &outline,
                                                            modelContext: context)
        let heading = try #require(addedHeading)
        let note = try #require(addedNote)
        #expect(heading.sortOrder > picked.sortOrder && note.sortOrder > heading.sortOrder,
                "picked \(picked.sortOrder), heading \(heading.sortOrder), note \(note.sortOrder)")
        #expect(heading.entryKind == .heading && note.entryKind == .prose)
        #expect(outline.suffix(2).map(\.id) == [heading.id, note.id], "The blocks were not added to the outline")
        #expect(heading.collection?.id == collection.id && heading.documentId.isEmpty && heading.text == "")
        Self.expectDistinctPositions(in: collection)
        withExtendedLifetime(container) {}
    }

    /// The tail of every change an editor makes to its outline. An entry added elsewhere in the same turn is not in the
    /// outline yet — the follow runs on the view's next update — and numbering the outline alone handed its position
    /// to the block the editor had just added.
    @Test("Renumbering after a change numbers an entry the outline has not followed after the outline")
    func renumberingLeavesNoSharedPosition() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, opened) = try Self.openCollection(["d1", "d2"], in: context)
        var outline = opened

        let picked = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d3", volumeId: Self.volume, collection: collection, modelContext: context)
        let addedHeading = CollectionEntryOrdering.appendBlock(kind: .heading, to: collection, outline: &outline,
                                                               modelContext: context)
        let heading = try #require(addedHeading)
        outline.move(fromOffsets: [2], toOffset: 0)   // the heading dragged to the top
        CollectionEntryOrdering.renumber(outline, in: collection)

        #expect(outline.map(\.sortOrder) == [0, 1, 2], "The outline is numbered in its order")
        #expect(outline.first?.id == heading.id)
        #expect(picked.sortOrder == 3, "The entry the outline had not followed holds \(picked.sortOrder)")
        Self.expectDistinctPositions(in: collection)
        withExtendedLifetime(container) {}
    }

    // MARK: The follow rule

    /// Both halves of the rule's contract: an outline in step is left alone (`nil` — so following writes and
    /// re-renders nothing), and one that is not gains the entry added elsewhere.
    @Test("An outline in step is left alone, and one the model has moved past gains the new entry")
    func anOutlineFollowsOnlyWhenTheModelMoved() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, outline) = try Self.openCollection(["d1", "d2"], in: context)
        #expect(CollectionEntryOrdering.reconciled(outline, with: collection) == nil,
                "An outline already in step with the model was replaced")

        let picked = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d3", volumeId: Self.volume, collection: collection, modelContext: context)
        let followed = CollectionEntryOrdering.reconciled(outline, with: collection)
        #expect(followed?.map(\.id) == outline.map(\.id) + [picked.id])
        withExtendedLifetime(container) {}
    }

    /// iCloud or another window can bring an entry whose position is not the last: it joins where it sits.
    @Test("An entry added elsewhere joins the outline at its position")
    func anEntryJoinsAtItsPosition() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, outline) = try Self.openCollection(["d1", "d2"], in: context)
        outline[1].sortOrder = 2
        let synced = CollectionDocumentDiscovery.appendToCollection(
            documentId: "d9", volumeId: Self.volume, collection: collection, modelContext: context)
        synced.sortOrder = 1

        let followed = try #require(CollectionEntryOrdering.reconciled(outline, with: collection))
        #expect(followed.map(\.documentId) == ["d1", "d9", "d2"])
        withExtendedLifetime(container) {}
    }

    /// One fixture per way an entry leaves: deleted from the context (still listed by `documentEntries` straight after
    /// the delete, which the `#require` checks), and moved to another collection.
    @Test("An entry deleted elsewhere, or moved to another collection, leaves the outline")
    func anEntryThatLeftTheModelLeavesTheOutline() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        let (collection, outline) = try Self.openCollection(["d1", "d2", "d3"], in: context)
        context.delete(outline[1])
        try #require(collection.documentEntries?.contains { $0.id == outline[1].id } == true,
                     "The deleted entry left documentEntries before a save; this fixture no longer tests the filter")
        #expect(CollectionEntryOrdering.reconciled(outline, with: collection)?.map(\.documentId) == ["d1", "d3"])

        let (source, moving) = try Self.openCollection(["d1", "d2"], in: context)
        let other = Collection(name: "Other")
        context.insert(other)
        moving[0].collection = other
        #expect(CollectionEntryOrdering.reconciled(moving, with: source)?.map(\.documentId) == ["d2"])
        withExtendedLifetime(container) {}
    }

    /// Data #1416 already damaged carries shared positions. At one, the outline's order holds — the fixture's ids
    /// sort the OTHER way, so an id tie-break alone would fail — and entries it did not hold go after it, by id, even
    /// the one whose id sorts first. Those two are inserted FIRST, so the model's own order puts them ahead: a
    /// comparator that called an outline entry and a new one equal would keep that order and fail (measured — the
    /// first version of this fixture inserted them last, and that mutant passed it).
    @Test("At a shared position the outline keeps its order, and entries it did not hold go after it")
    func aSharedPositionKeepsTheOutlinesOrder() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Collided")
        context.insert(collection)
        func entry(_ documentId: String, id: String) throws -> CollectionEntry {
            let entry = CollectionEntry(collectionId: collection.id, documentId: documentId, volumeId: Self.volume,
                                        sortOrder: 1)
            entry.id = try #require(UUID(uuidString: id))
            entry.collection = collection
            context.insert(entry)
            return entry
        }
        _ = try entry("dW", id: "88888888-0000-0000-0000-000000000000")
        _ = try entry("dZ", id: "11111111-0000-0000-0000-000000000000")
        let shownFirst = try entry("dX", id: "FFFFFFFF-0000-0000-0000-000000000000")
        let shownSecond = try entry("dY", id: "22222222-0000-0000-0000-000000000000")
        let outline = [shownFirst, shownSecond]
        try #require(CollectionEntryOrdering.liveEntries(of: collection).prefix(2).map(\.documentId) == ["dW", "dZ"],
                     "The model no longer lists the new entries first, so this fixture cannot tell the tie-break apart")

        let followed = try #require(CollectionEntryOrdering.reconciled(outline, with: collection))
        #expect(followed.map(\.documentId) == ["dX", "dY", "dZ", "dW"])
        withExtendedLifetime(container) {}
    }

    /// Another window dragged an entry: the outline takes its new place rather than numbering it back.
    @Test("An entry moved elsewhere takes its new place in the outline")
    func anEntryMovedElsewhereTakesItsPlace() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, outline) = try Self.openCollection(["d1", "d2"], in: context)
        outline[0].sortOrder = 2
        #expect(CollectionEntryOrdering.reconciled(outline, with: collection)?.map(\.documentId) == ["d2", "d1"])
        withExtendedLifetime(container) {}
    }

    #if os(iOS)
    // MARK: The follow, hosted

    /// The modifier both editors apply, in a window, driven by SwiftUI's own `onChange`: the picker's append reaches
    /// the outline.
    @Test("The editors' follow brings an entry added elsewhere into the outline")
    func theFollowBringsAnEntryIn() async throws {
        try await Self.withHostedFollow(["d1", "d2"]) { collection, host, context in
            let picked = CollectionDocumentDiscovery.appendToCollection(
                documentId: "d3", volumeId: Self.volume, collection: collection, modelContext: context)
            #expect(await Self.settle { host.outline.contains { $0.id == picked.id } },
                    "The outline never gained the entry added elsewhere: \(host.outline.map(\.documentId))")
            #expect(host.outline.map(\.documentId) == ["d1", "d2", "d3"])
        }
    }

    /// Moving an entry to another collection changes the relationship at once, with no save — the follow drops it.
    @Test("The editors' follow drops an entry moved to another collection")
    func theFollowDropsAnEntryThatLeft() async throws {
        try await Self.withHostedFollow(["d1", "d2"]) { collection, host, context in
            let other = Collection(name: "Other")
            context.insert(other)
            let leaving = try #require(host.outline.first)
            leaving.collection = other
            #expect(await Self.settle { !host.outline.contains { $0.id == leaving.id } },
                    "The outline kept an entry another collection now holds: \(host.outline.map(\.documentId))")
            #expect(host.outline.map(\.documentId) == ["d2"])
        }
    }

    /// Another window dragged an entry: a change of POSITION alone — no entry came or went — so it is the one case
    /// that tells what the follow watches. Keyed on the entry count, or on the set of ids, or on the ids in the model's
    /// own unsorted order, it would never fire here, and every other hosted test would still pass.
    @Test("The editors' follow takes an entry another window moved to its new place")
    func theFollowTakesAnEntryMovedElsewhere() async throws {
        try await Self.withHostedFollow(["d1", "d2"]) { _, host, _ in
            let moving = try #require(host.outline.first)
            moving.sortOrder = 2
            #expect(await Self.settle { host.outline.map(\.documentId) == ["d2", "d1"] },
                    "The outline kept the old order after another window moved an entry: \(host.outline.map(\.documentId))")
        }
    }

    /// Another window deleted an entry and saved, as both editors do straight after a delete: the follow drops it.
    @Test("The editors' follow drops an entry another window deleted")
    func theFollowDropsAnEntryDeletedElsewhere() async throws {
        try await Self.withHostedFollow(["d1", "d2"]) { _, host, context in
            let deleted = try #require(host.outline.first)
            context.delete(deleted)
            try context.save()
            #expect(await Self.settle { host.outline.map(\.documentId) == ["d2"] },
                    "The outline kept an entry another window deleted: \(host.outline.map(\.documentId))")
        }
    }

    /// What an export made from the open editor serialises: the export sheet is handed the editor's outline
    /// (`ExportSheetView(entries: sortedEntries)`), and the resolver here is the one it runs. The document added
    /// elsewhere is exported, in its place.
    @Test("An export made from the followed outline includes the document added elsewhere")
    func anExportIncludesTheEntryAddedElsewhere() async throws {
        try await Self.withHostedFollow(["d1", "d2"]) { collection, host, context in
            CollectionDocumentDiscovery.appendToCollection(
                documentId: "d3", volumeId: Self.volume, collection: collection, modelContext: context)
            _ = await Self.settle { host.outline.count == 3 }
            let items = try await CollectionContentResolver(appState: AppState(), modelContext: context)
                .resolve(collection: collection, entries: host.outline, allNotes: [], purpose: .export)
            #expect(items.documents.map(\.documentId) == ["d1", "d2", "d3"],
                    "The export carried \(items.documents.map(\.documentId))")
        }
    }

    /// The REAL iOS editor, hosted: a document added elsewhere becomes a row of its outline — the state its live
    /// preview and export sheet read too. Counted from the form's own `UICollectionView`, on any iOS device.
    @Test("A document added elsewhere appears in the open editor")
    func aDocumentAddedElsewhereAppearsInTheOpenEditor() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, _) = try Self.openCollection(["d1"], in: context)
        let editor = try RealEditorHost(collection: collection, container: container, appState: AppState())

        var failure: (any Error)?
        do {
            try #require(await Self.settle { editor.formRowCount > 0 },
                         "The hosted editor never listed a row, so it is not on screen")
            // Let the first layout finish before taking the count the append must move.
            try? await Task.sleep(for: .milliseconds(300))
            let before = editor.formRowCount
            CollectionDocumentDiscovery.appendToCollection(
                documentId: "d2", volumeId: Self.volume, collection: collection, modelContext: context)
            #expect(await Self.settle { editor.formRowCount == before + 1 },
                    "The open editor still lists \(editor.formRowCount) rows after a document was added elsewhere (\(before) before)")
        } catch { failure = error }
        if !(await editor.close()) {
            Self.parkedContainers.append(container)
            Issue.record("The hosted editor outlived its window; its container is kept so its models stay valid")
        }
        withExtendedLifetime(container) {}
        if let failure { throw failure }
    }

    /// The follow never fires for the value it starts on, so the REAL iOS editor must open in the order it follows. It
    /// is opened over an entry deleted but not saved — which `documentEntries` still lists (#1359) — and then a document
    /// is added elsewhere. An editor that opened in step lists one row more; one that opened listing the deleted entry
    /// lists the same number, because the follow drops that entry in the same update that brings the new one in.
    @Test("An editor opened over an entry deleted but not yet saved does not list it")
    func anEditorOpensInStepWithTheModel() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        // No autosave: a save would take the entry out of `documentEntries` and hide what the editor opened with.
        context.autosaveEnabled = false
        let (collection, opened) = try Self.openCollection(["d1", "d2"], in: context)
        let deletedId = opened[1].id
        context.delete(opened[1])
        try #require(collection.documentEntries?.contains { $0.id == deletedId } == true,
                     "The deleted entry left documentEntries before a save; this fixture no longer tests the seed")
        let editor = try RealEditorHost(collection: collection, container: container, appState: AppState())

        var failure: (any Error)?
        do {
            try #require(await Self.settle { editor.formRowCount > 0 },
                         "The hosted editor never listed a row, so it is not on screen")
            try? await Task.sleep(for: .milliseconds(300))
            let before = editor.formRowCount
            CollectionDocumentDiscovery.appendToCollection(
                documentId: "d3", volumeId: Self.volume, collection: collection, modelContext: context)
            #expect(await Self.settle { editor.formRowCount == before + 1 },
                    "The editor lists \(editor.formRowCount) rows after a document was added (\(before) before): it opened listing the deleted entry")
        } catch { failure = error }
        if !(await editor.close()) {
            Self.parkedContainers.append(container)
            Issue.record("The hosted editor outlived its window; its container is kept so its models stay valid")
        }
        withExtendedLifetime(container) {}
        if let failure { throw failure }
    }
    #endif

    // MARK: Both editors' wiring, read from source

    /// The runtime tests above drive the rules and the iOS editor's follow; the editors' private mutations —
    /// Add Section Heading, Add Note Block, the renumber that ends every change — and the whole Mac pane, which no test
    /// target hosts, are read from source. Each editor must follow, number and append through the shared rule, and
    /// nothing in either may take a count as a position again.
    ///
    /// `renumberSites` is how many numbering functions the editor has — one on iOS (`reindexEntries`, which
    /// `finishOutlineMutation` calls), two on the Mac (`reindexEntries` and `finishOutlineMutation`, each numbering
    /// itself) — so reverting ONE of the Mac's to a loop of its own fails here, however the loop is spelled: nothing in
    /// either editor may assign a position at all.
    @Test("Both editors follow the model, number and append through the shared rule, and take no count as a position",
          arguments: [("FRUSExplorer/Collections/CollectionEditorView.swift", 1),
                      ("FRUSExplorer/Collections/MacCollectionManagerView.swift", 2)])
    func bothEditorsUseTheSharedRule(_ path: String, renumberSites: Int) throws {
        let code = try Self.source(path)
        let follows = Self.lines(in: code,
                                 containing: ".modifier(CollectionEntriesModelSync(outline: $sortedEntries, collection: collection))")
        #expect(follows.count == 1, "\(path) follows the model with CollectionEntriesModelSync at \(follows), not once")
        // The follow never fires for the value it starts on, so the outline must START in the order it follows.
        let seeds = Self.lines(in: code, containing: "_sortedEntries = State(initialValue: CollectionEntryOrdering.modelOrder(of: ")
        let ownSorts = Self.lines(in: code, containing: "documentEntries ?? []).sorted")
        #expect(seeds.count == 1 && ownSorts.isEmpty,
                "\(path) seeds its outline from modelOrder at \(seeds) and sorts the model itself at \(ownSorts)")
        let blocks = Self.lines(in: code, containing:
            "CollectionEntryOrdering.appendBlock(kind: kind, to: collection, outline: &sortedEntries,")
        #expect(blocks.count == 1, "\(path)'s Add Section Heading / Add Note Block appends through appendBlock at \(blocks)")
        let renumbers = Self.lines(in: code, containing: "CollectionEntryOrdering.renumber(sortedEntries, in: collection)")
        #expect(renumbers.count == renumberSites,
                "\(path) numbers through renumber(_:in:) at \(renumbers); its \(renumberSites) numbering function(s) must all")
        let countSites = Self.lines(in: code, containing: "sortOrder: sortedEntries")
            + (try Self.lines(in: code, matching: #"\.sortOrder\s*[-+]?=(?!=)"#))
        #expect(countSites.isEmpty, "\(path) still assigns a position of its own at: \(countSites)")
        // The outline can now change under an open sheet, so the inline New Note sheet names its entry by id: an
        // index taken when the sheet opened would link the note to whichever entry sits there when it closes.
        let indexed = Self.lines(in: code, containing: "ctx.entryIndex")
        #expect(indexed.isEmpty, "\(path) links a new note to an entry by its outline index at: \(indexed)")
    }

    /// The append helpers themselves: each takes its position from the shared rule, not from a count.
    @Test("Every append helper takes its position from nextSortOrder",
          arguments: ["FRUSExplorer/Collections/CollectionAddDocumentsSheet.swift",
                      "FRUSExplorer/Collections/CollectionExcerpts.swift"])
    func everyAppendHelperUsesTheSharedRule(_ path: String) throws {
        let code = try Self.source(path)
        let calls = Self.lines(in: code, containing: "CollectionEntryOrdering.nextSortOrder(in: collection")
        #expect(calls.count == 2, "\(path) takes positions from nextSortOrder at \(calls); its two append helpers must both")
        let counts = Self.lines(in: code, containing: "= sortedEntries.count")
            + Self.lines(in: code, containing: ".map(\\.sortOrder).max()")
        #expect(counts.isEmpty, "\(path) still computes a position of its own at: \(counts)")
    }

    // MARK: Fixtures

    /// The volume every fixture document is in.
    private static let volume = "frus1961-63v11"

    /// Containers whose host outlived its window, kept so their models stay valid (see `CollectionEditorNamingTests`).
    private static var parkedContainers: [ModelContainer] = []

    /// A saved collection holding a document entry per id in `documents`, appended through the editor's own
    /// Add Documents call into the returned outline — the state an open editor is in.
    private static func openCollection(_ documents: [String],
                                       in context: ModelContext) throws -> (Collection, [CollectionEntry]) {
        let collection = Collection(name: "Open")
        context.insert(collection)
        var outline: [CollectionEntry] = []
        CollectionDocumentDiscovery.appendEntries(documents.map { (documentId: $0, volumeId: volume) },
                                                  collection: collection, sortedEntries: &outline,
                                                  modelContext: context)
        try context.save()
        return (collection, outline)
    }

    /// An excerpt capture from `documentId`.
    private static func capture(_ documentId: String) -> CollectionExcerptCapture {
        CollectionExcerptCapture(text: "A passage.", volumeId: volume, documentId: documentId, start: 0, end: 10,
                                 renderingVersion: nil, colorTag: nil)
    }

    /// Records an issue naming every position two of `collection`'s entries share.
    private static func expectDistinctPositions(in collection: Collection) {
        let positions = (collection.documentEntries ?? []).map(\.sortOrder)
        let shared = Dictionary(grouping: positions, by: { $0 }).filter { $0.value.count > 1 }.keys.sorted()
        #expect(shared.isEmpty, "Entries share the positions \(shared) among \(positions.sorted())")
    }

    /// The file at `path`, from the source tree.
    private static func source(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(contentsOf: root.appending(path: path), encoding: .utf8)
        #expect(text.count > 1_000, "\(path) read \(text.count) characters; the scan read nothing")
        return text
    }

    /// The 1-based numbers of the lines of `code` where `needle` occurs as CODE — before any `//` on its line — so a
    /// commented-out call, or a doc comment naming one, does not count. Measured: the first version counted comments,
    /// and passed with the iOS editor's follow commented out. Block comments are not blanked; none of the files these
    /// tests read contains one.
    private static func lines(in code: String, containing needle: String) -> [Int] {
        code.components(separatedBy: "\n").enumerated().compactMap { index, line in
            guard let hit = line.range(of: needle) else { return nil }
            if let comment = line.range(of: "//"), comment.lowerBound < hit.lowerBound { return nil }
            return index + 1
        }
    }

    /// ``lines(in:containing:)`` for a regular expression: the lines where `pattern` first matches as CODE.
    private static func lines(in code: String, matching pattern: String) throws -> [Int] {
        let regex = try Regex(pattern)
        return code.components(separatedBy: "\n").enumerated().compactMap { index, line in
            guard let hit = line.firstMatch(of: regex) else { return nil }
            if let comment = line.range(of: "//"), comment.lowerBound < hit.range.lowerBound { return nil }
            return index + 1
        }
    }

    /// Pumps the main run loop until `condition` holds or `timeout` passes, and reports whether it held.
    private static func settle(timeout: Duration = .seconds(5), until condition: () -> Bool) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while clock.now < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }

    #if os(iOS)
    /// Hosts ``CollectionEntriesModelSync`` over an outline seeded the way the editors seed theirs, for a saved
    /// collection of `documents`; runs `body`; then takes the host down before the container goes.
    private static func withHostedFollow(
        _ documents: [String],
        _ body: @MainActor (Collection, FollowHost, ModelContext) async throws -> Void
    ) async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, _) = try openCollection(documents, in: context)
        let host = try FollowHost(collection: collection)
        var failure: (any Error)?
        do { try await body(collection, host, context) } catch { failure = error }
        if !(await host.close()) {
            parkedContainers.append(container)
            Issue.record("The hosted follow outlived its window; its container is kept so its models stay valid")
        }
        withExtendedLifetime(container) {}
        if let failure { throw failure }
    }
    #endif
}

#if os(iOS)
/// Stands in for an editor's `sortedEntries` and hosts ``CollectionEntriesModelSync`` over a binding into it, in a
/// window of the test host's scene. `@Observable`, so a change to the outline re-renders the host the way a change to
/// the editor's `@State` re-renders the editor.
@MainActor
@Observable
private final class FollowHost {
    /// The outline.
    var outline: [CollectionEntry]
    /// The window hosting the modifier; `nil` once closed.
    @ObservationIgnored private var window: UIWindow?

    /// Seeds the outline from `collection` as the editors' `init`s do, and hosts the modifier in a visible window.
    init(collection: Collection) throws {
        outline = CollectionEntryOrdering.modelOrder(of: collection)
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to host the modifier in")
        let sync = CollectionEntriesModelSync(outline: Binding(get: { self.outline }, set: { self.outline = $0 }),
                                              collection: collection)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Color.clear.modifier(sync))
        window.isHidden = false
        window.layoutIfNeeded()
        self.window = window
    }

    /// Takes the window down and waits for the hosting controller to deallocate. Returns whether it went.
    func close() async -> Bool {
        weak let controller = window?.rootViewController
        window?.isHidden = true
        window?.rootViewController = nil
        window = nil
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(2))
        while controller != nil, clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(10))
        }
        return controller == nil
    }
}
#endif

// MARK: - SectionDefaultsSaveTests (MACCOL), retired by L44

// `SectionDefaultsSaveTests` hosted `CollectionAttributesRows`, a heading's Section defaults sheet's copy of the
// collection's description, subtitle, author line and three export switches, and held each to a save as it was made
// (MACCOL). L44 took those rows out of the section's sheet with the view (the design's §5.2: a section's sheet holds the
// section's seven and nothing of the collection's), so nothing is left for it to host. The three switches are step 2's
// now, bound through the editor's `committing(`, which `everyEditorControlCommitsThroughItsBinding` pins and
// `CollectionEditorTitleTests`' step 2 tests drive; the fields are Collection settings' own, which
// `CollectionEditorNamingTests` holds to a save with each edit.

// MARK: - CollectionApparatusRowsTests (L44)

/// Step 2's ticks are the outline's rows (L44; the Collections design's §4.3): a tick inserts its block at its usual
/// place, a Chronology first and the Note on the Text last; a shortcut removes every row of a type it leaves out; and
/// *Undo* puts each removed row back at its own place, with the contents style and the word cloud. The UI suites drive
/// the same calls through the editors (`CollectionTemplateStepsTests`); these hold the outline each one leaves.
///
/// Version history:
///   1.0 — L44: initial implementation
@Suite("Step 2's ticks are the outline's rows, and Undo puts the outline back (L44)")
@MainActor
struct CollectionApparatusRowsTests {

    /// A row of a fixture outline.
    enum Row {
        case heading(String, level: Int = 1)
        case document(String)
        case block(CollectionGeneratedBlockType)
    }

    @Test("A tick inserts its block at its usual place: a Chronology first, the Note on the Text last, others before it")
    func aTickInsertsAtTheBlocksUsualPlace() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, start) = try Self.collection([.document("d1"), .document("d2")], in: context)
        var outline = start
        for type in [CollectionGeneratedBlockType.noteOnTheText, .bibliography, .chronology, .personsIndex] {
            CollectionApparatusRows.insert(type, into: collection, outline: &outline, modelContext: context)
        }
        #expect(Self.names(outline) == [Self.name(.chronology), "d1", "d2", Self.name(.bibliography),
                                        Self.name(.personsIndex), Self.name(.noteOnTheText)])
        withExtendedLifetime(container) {}
    }

    @Test("All adds each block the outline lacks at its usual place, and Undo takes out only what it added")
    func allThenUndo() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, start) = try Self.collection([.heading("Cables"), .document("d1"), .document("d2")], in: context)
        var outline = start
        let all = CollectionApparatusSettings(contentsStyle: .citation, wordCloud: true,
                                              blocks: Set(CollectionGeneratedBlockType.allCases))
        let undo = CollectionApparatusRows.apply(all, to: collection, outline: &outline, modelContext: context)
        let middle: [String] = all.orderedBlocks.filter { $0 != .chronology && $0 != .noteOnTheText }.map(Self.name)
        let expected: [String] = [Self.name(.chronology), "§Cables", "d1", "d2"] + middle + [Self.name(.noteOnTheText)]
        #expect(Self.names(outline) == expected)
        #expect(collection.includeWordCloud)
        #expect(undo.removed.isEmpty)
        #expect(undo.added.count == CollectionGeneratedBlockType.allCases.count)
        #expect(Set(undo.change.added) == Set(CollectionGeneratedBlockType.allCases))

        CollectionApparatusRows.undo(undo, collection: collection, outline: &outline, modelContext: context)
        #expect(Self.names(outline) == ["§Cables", "d1", "d2"])
        #expect(!collection.includeWordCloud)
        withExtendedLifetime(container) {}
    }

    /// A block can be in a collection twice, and the reader can have moved a row from its usual place: an untick takes
    /// out every row of its type, and *Undo* puts each back where it stood, not where a new one would go.
    @Test("None removes every row of each block, and Undo puts each back at its own place, with the style and the cloud")
    func noneThenUndoPutsEachRowBackAtItsPlace() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, start) = try Self.collection(
            [.block(.bibliography), .document("d1"), .block(.bibliography), .document("d2"), .block(.noteOnTheText)],
            in: context)
        collection.tocStyle = CollectionToCStyle.headerAndDateline.rawValue
        collection.includeWordCloud = true
        var outline = start
        let before = Self.names(outline)

        let none = CollectionApparatusSettings(contentsStyle: .citation, wordCloud: false, blocks: [])
        let undo = CollectionApparatusRows.apply(none, to: collection, outline: &outline, modelContext: context)
        #expect(Self.names(outline) == ["d1", "d2"])
        #expect(collection.tocStyle == CollectionToCStyle.citation.rawValue)
        #expect(!collection.includeWordCloud)
        #expect(undo.removed.map { $0.index } == [0, 2, 4], "Each removed row keeps its place in the outline before")
        #expect(Set(undo.change.removed) == [.bibliography, .noteOnTheText])

        CollectionApparatusRows.undo(undo, collection: collection, outline: &outline, modelContext: context)
        #expect(Self.names(outline) == before)
        #expect(collection.tocStyle == CollectionToCStyle.headerAndDateline.rawValue)
        #expect(collection.includeWordCloud)
        withExtendedLifetime(container) {}
    }

    // MARK: Fixtures

    /// A saved collection holding `rows` in order, each in place at its index, and its outline.
    static func collection(_ rows: [Row], in context: ModelContext) throws -> (Collection, [CollectionEntry]) {
        let collection = Collection(name: "Apparatus")
        context.insert(collection)
        var outline: [CollectionEntry] = []
        for (index, row) in rows.enumerated() {
            let entry: CollectionEntry
            switch row {
            case let .heading(text, level):
                entry = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "", sortOrder: index)
                entry.entryKind = .heading
                entry.text = text
                entry.level = level
            case let .document(id):
                entry = CollectionEntry(collectionId: collection.id, documentId: id, volumeId: "v1", sortOrder: index)
            case let .block(type):
                entry = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "", sortOrder: index)
                entry.entryKind = .generated
                entry.generatedBlockType = type.rawValue
            }
            entry.collection = collection
            context.insert(entry)
            outline.append(entry)
        }
        try context.save()
        return (collection, outline)
    }

    /// A block's name in `names(_:)`.
    static func name(_ type: CollectionGeneratedBlockType) -> String { "[\(type.rawValue)]" }

    /// The outline as words: a block as `[type]`, a heading as `§text`, a document as its id.
    static func names(_ outline: [CollectionEntry]) -> [String] {
        outline.map { entry in
            if let type = CollectionApparatusRows.blockType(of: entry) { return name(type) }
            if entry.entryKind == .heading { return "§" + (entry.text ?? "") }
            return entry.documentId
        }
    }
}

// MARK: - CollectionOwnSettingsTests (L44)

/// What a choice follows, and the rows that set their own (L44; the Collections design's §4.2): a picker's first
/// choice names what it follows and its value, *Follow the section: Off* under a section that sets one and *Follow the
/// collection: On* elsewhere, for a document and for a section, whose own value is never what it follows; the count at
/// the collection lists the rows that set their own, and *Clear* returns them to following. A heading's headnote is its
/// default, never its own switch (J24). The UI suite reads the words on a section's sheet
/// (`CollectionTemplateStepsTests`); a document under a section that sets its own is reached only here.
///
/// Version history:
///   1.0 — L44: initial implementation
@Suite("What a choice follows, the rows that set their own, and Clear (L44)")
@MainActor
struct CollectionOwnSettingsTests {

    /// Footnotes on at the collection; *Cables* sets them off for its documents and its subsection, *Memoranda* closes
    /// that section and sets nothing, and `d3` sets them on for itself.
    private static func fixture(in context: ModelContext) throws -> (Collection, [CollectionEntry]) {
        let (collection, outline) = try CollectionApparatusRowsTests.collection(
            [.heading("Cables"), .document("d1"), .heading("Annexes", level: 2), .document("d2"),
             .heading("Memoranda"), .document("d3")], in: context)
        collection.effectiveIncludeFootnotes = true
        outline[0].includeFootnotesOverride = false
        outline[5].includeFootnotesOverride = true
        try context.save()
        return (collection, outline)
    }

    private static func words(_ entry: CollectionEntry) -> String {
        CollectionOwnSettings.followedWords(.footnotes, by: entry, promptName: { _ in "" })
    }

    @Test("A document follows the nearest section that sets a value, else the collection, and says which")
    func aDocumentSaysWhatItFollows() throws {
        let container = try ModelContainer.makeTestContainer()
        let (_, outline) = try Self.fixture(in: container.mainContext)
        #expect(Self.words(outline[1]) == "Follow the section: Off")
        #expect(Self.words(outline[3]) == "Follow the section: Off", "A subsection's document follows the section above")
        #expect(Self.words(outline[5]) == "Follow the collection: On", "Memoranda closed Cables' section")
        withExtendedLifetime(container) {}
    }

    @Test("A section follows the sections around it, never its own value")
    func aSectionSaysWhatItFollows() throws {
        let container = try ModelContainer.makeTestContainer()
        let (_, outline) = try Self.fixture(in: container.mainContext)
        #expect(Self.words(outline[0]) == "Follow the collection: On", "Cables' own Off is not what it follows")
        #expect(Self.words(outline[2]) == "Follow the section: Off", "Annexes follows Cables, around it")
        #expect(Self.words(outline[4]) == "Follow the collection: On")
        withExtendedLifetime(container) {}
    }

    @Test("The count lists the rows that set their own, in order, and Clear returns the chosen ones to following")
    func theCountAndClear() throws {
        let container = try ModelContainer.makeTestContainer()
        let (_, outline) = try Self.fixture(in: container.mainContext)
        let own = CollectionOwnSettings.rows(setting: .footnotes, in: outline)
        #expect(own.map(\.id) == [outline[0].id, outline[5].id])
        #expect(CollectionOwnSettings.countPhrase(own.count) == "2 set their own")
        #expect(CollectionOwnSettings.countPhrase(1) == "1 sets its own")
        #expect(own.map { CollectionOwnSettings.valueName(.footnotes, of: $0, promptName: { _ in "" }) } == ["Off", "On"])
        #expect(CollectionOwnSettings.rowName(outline[0], headers: [:]) == "Cables")

        CollectionOwnSettings.clear(.footnotes, of: [outline[0]])
        #expect(outline[0].includeFootnotesOverride == nil)
        #expect(CollectionOwnSettings.rows(setting: .footnotes, in: outline).map(\.id) == [outline[5].id])
        #expect(Self.words(outline[1]) == "Follow the collection: On", "Cleared, Cables no longer sets d1's footnotes")
        withExtendedLifetime(container) {}
    }

    /// The builds of 2026-07-01 to 07-11 stored an unseen `false` in a heading's `includeHeadnote` (J24), so a heading's
    /// headnote is read from its own field, `headnoteDefault`, and *Clear* leaves the old field as it was.
    @Test("A heading's headnote is its default, never its own switch, and Clear leaves the old field alone (J24)")
    func aHeadingsHeadnoteIsItsDefault() throws {
        let container = try ModelContainer.makeTestContainer()
        let (_, outline) = try CollectionApparatusRowsTests.collection([.heading("Cables"), .document("d1")],
                                                                      in: container.mainContext)
        let heading = outline[0], document = outline[1]
        heading.includeHeadnote = false
        #expect(CollectionOwnSettings.rows(setting: .headnotes, in: outline).isEmpty)
        heading.headnoteDefault = true
        document.includeHeadnote = true
        #expect(CollectionOwnSettings.rows(setting: .headnotes, in: outline).map(\.id) == [heading.id, document.id])

        CollectionOwnSettings.clear(.headnotes, of: [heading, document])
        #expect(heading.headnoteDefault == nil)
        #expect(heading.includeHeadnote == false, "Clear wrote over the heading's old field")
        #expect(document.includeHeadnote == nil)
        withExtendedLifetime(container) {}
    }

    @Test("The opening is the collection's alone; every other setting a section or a document can set")
    func theOpeningIsTheCollectionsAlone() {
        #expect(CollectionSetting.allCases.filter { !CollectionOwnSettings.cascades($0) } == [.opening])
    }
}

// MARK: - CollectionChipStyleTests (#1477)

/// The colours a collection row's accent chips — the Configure / Section defaults pill and the status chips — and the
/// heading's prompt are drawn in, by the row's background prominence (#1477). On a selected Mac row the selection is
/// the accent colour, and the chips were drawn accent on accent-at-12 % over it, the heading's prompt dark on it, so
/// both were hard to read. At `.increased` prominence they are drawn in white instead; at `.standard` they keep the
/// theme's colours, so an unselected row — and every iOS row — looks as it did.
///
/// Colours are compared RESOLVED, in a default environment, so the test reads what would be drawn rather than how the
/// `Color` was spelled. `CollectionRowChipContrastSourceTests` pins that the views ask this function at their row's
/// prominence; this suite pins what it answers.
///
/// Version history:
///   1.0 — #1477: initial implementation
@Suite("A collection row's chips and heading prompt stay legible on a selected row (#1477)")
@MainActor
struct CollectionChipStyleTests {

    @Test("On a selected row the chips are white on a white tint, and the heading's prompt is a lighter white")
    func selectedRowsDrawInWhite() throws {
        let environment = EnvironmentValues()
        let colors = CollectionChipStyle.colors(on: .increased)
        let label = colors.foreground.resolve(in: environment)
        let fill = colors.background.resolve(in: environment)
        #expect(label.red == 1 && label.green == 1 && label.blue == 1 && label.opacity == 1,
                "the chip's label on a selected row resolves to \(label), not white")
        #expect(fill.red == 1 && fill.green == 1 && fill.blue == 1 && fill.opacity > 0 && fill.opacity < 0.5,
                "the chip's fill on a selected row resolves to \(fill), not a white tint")
        let prompt = try #require(CollectionChipStyle.promptColor(on: .increased),
                                  "the heading's prompt on a selected row keeps the field's own colour")
        let resolved = prompt.resolve(in: environment)
        #expect(resolved.red == 1 && resolved.green == 1 && resolved.blue == 1
                    && resolved.opacity > 0.5 && resolved.opacity < 1,
                "the heading's prompt on a selected row resolves to \(resolved), not a lighter white")
    }

    @Test("On an unselected row the chips keep the theme's accent, and the prompt the field's own colour")
    func standardRowsKeepTheTheme() {
        let environment = EnvironmentValues()
        let colors = CollectionChipStyle.colors(on: .standard)
        #expect(colors.foreground.resolve(in: environment) == FRUSTheme.overrideChipForeground.resolve(in: environment))
        #expect(colors.background.resolve(in: environment) == FRUSTheme.overrideChipBackground.resolve(in: environment))
        #expect(CollectionChipStyle.promptColor(on: .standard) == nil,
                "an unselected row's heading prompt must keep the text field's own placeholder colour")
    }
}

// MARK: - ListExportTests (#1371)

/// The DOCX and PDF exporters read the same `.listBlock` the reader does, and both hard-coded a
/// `"• "` where the volume printed `(1)`, `2.` or `a.` (#1371). They now print the label, the
/// list's heading, and the other children of `<list>` the converter keeps — without letting any
/// of that text advance the highlight tracker, which counts only the flat text.
///
/// The DOCX package is written stored (uncompressed), so `word/document.xml` is searchable in
/// the archive bytes; the PDF is read back through PDFKit.
@Suite("List heads and labels in DOCX and PDF exports (#1371)")
struct ListExportTests {

    /// Exports `model` as one collection document and returns the DOCX package bytes as text.
    private func docxText(_ model: FRUSDocumentRenderModel,
                          highlights: [ExportHighlight] = []) async throws -> String {
        let doc = CollectionExportDocument(
            documentId: model.documentId, volumeId: "frus1961-63v05", sortOrder: 1,
            title: "Memorandum of Conversation", bodyText: "", renderModel: model,
            highlights: highlights)
        var options = CollectionExportOptions()
        options.applyHighlights = !highlights.isEmpty
        let url = try await DocxCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Lists", note: nil),
            items: [.document(doc)], options: options)
        return String(decoding: try Data(contentsOf: url), as: UTF8.self)
    }

    /// Exports `model` as one collection document and returns the PDF's page text.
    private func pdfText(_ model: FRUSDocumentRenderModel) async throws -> String {
        let doc = CollectionExportDocument(
            documentId: model.documentId, volumeId: "frus1961-63v05", sortOrder: 1,
            title: "Memorandum of Conversation", bodyText: "", renderModel: model)
        let url = try await PDFCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Lists", note: nil), items: [.document(doc)])
        let pdf = try #require(PDFDocument(data: try Data(contentsOf: url)))
        return (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n")
    }

    /// The `<w:p>…</w:p>` paragraph of `xml` that contains `needle`.
    private func paragraph(containing needle: String, in xml: String) throws -> String {
        let hit = try #require(xml.range(of: needle), "\"\(needle)\" is not in document.xml")
        let open = try #require(xml.range(of: "<w:p>", options: .backwards,
                                           range: xml.startIndex..<hit.lowerBound))
        let close = try #require(xml.range(of: "</w:p>", range: hit.upperBound..<xml.endIndex))
        return String(xml[open.lowerBound..<close.upperBound])
    }

    /// d84's labelled list sits inside a `<p>`, which Word cannot hold; the exporter splits the
    /// paragraph around it (`paragraphsDocx`), so its six labels print too. `everyChild`'s list
    /// is a direct child of the document; d84's two headed lists are direct children too.
    @Test("DOCX prints each printed label where the bullet was, and the list's heading")
    func docxPrintsLabelsAndHeadings() async throws {
        let d84 = try await docxText(try await ListShapeFixtures.renderModel(ListShapeFixtures.d84))
        #expect(d84.contains("SUBJECT"))
        #expect(d84.contains("PARTICIPANTS:"))
        // The two unlabelled items (SUBJECT's and PARTICIPANTS') keep their bullet.
        let subject = try paragraph(containing: "Vienna Meeting Between", in: d84)
        #expect(subject.contains("•"))
        // The labelled list inside the paragraph: the paragraph's own words, then each item.
        let lead = try paragraph(containing: "During lunch the conversation", in: d84)
        #expect(!lead.contains("During the discussion"), "the list must not print as runs of the paragraph: \(lead)")
        for (label, words) in [("(1)", "During the discussion"), ("(2)", "In discussing agricultural"),
                               ("(3)", "With reference to Gagarin"), ("(6)", "In response to the toast")] {
            let para = try paragraph(containing: words, in: d84)
            let labelAt = try #require(para.range(of: ">\(label)<"), "\(label) is not in the paragraph of \"\(words)\"")
            let wordsAt = try #require(para.range(of: words))
            #expect(labelAt.lowerBound < wordsAt.lowerBound, "\(label) must precede its item")
        }

        let xml = try await docxText(try await ListShapeFixtures.renderModel(ListShapeFixtures.everyChild))
        #expect(xml.contains("Recommendations:"))
        for (label, words) in [("a.", "First item text."), ("b.", "Second item text."),
                               ("c", "Third item text.")] {
            let para = try paragraph(containing: words, in: xml)
            let labelAt = try #require(para.range(of: ">\(label)<"), "\(label) is not in the paragraph of \"\(words)\"")
            let wordsAt = try #require(para.range(of: words))
            #expect(labelAt.lowerBound < wordsAt.lowerBound, "\(label) must precede its item")
            #expect(!para.contains("•"), "a labelled item must not also carry a bullet: \(para)")
        }
    }

    @Test("PDF prints each printed label before its item, and the list's heading")
    func pdfPrintsLabelsAndHeadings() async throws {
        let model = try await ListShapeFixtures.renderModel(ListShapeFixtures.d84)
        let text = try await pdfText(model)
        for printed in ["SUBJECT", "PARTICIPANTS:", "(1) During the discussion",
                        "(2) In discussing agricultural", "(6) In response to the toast"] {
            #expect(text.contains(printed), "the PDF does not print \"\(printed)\"")
        }
        #expect(!text.contains("• (1)") && !text.contains("•(1)"))
    }

    @Test("Every other list child prints in DOCX and PDF, and a page break between items does not split the list in Word")
    func everyListChildPrints() async throws {
        let model = try await ListShapeFixtures.renderModel(ListShapeFixtures.everyChild)
        let xml = try await docxText(model)
        for printed in ["Recommendations:", "By desire and on behalf of the meeting:",
                        ">a.<", ">b.<", "Henry A. Kissinger", ">[Figure]<"] {
            #expect(xml.contains(printed), "DOCX does not print \(printed)")
        }
        // Two <pb/>s sit between items b. and c. A page break inside an item has always been
        // silent in Word; one between items stays silent too rather than breaking a numbered
        // list. (The package has page breaks of its own — after the cover — so the check is
        // scoped to the list.)
        let second = try #require(xml.range(of: "Second item text."))
        let third = try #require(xml.range(of: "Third item text."))
        #expect(second.upperBound < third.lowerBound)
        let between = xml[second.upperBound..<third.lowerBound]
        #expect(between.contains(">[Figure]<"), "the figure between the page breaks must print")
        // #1516: on a line of its own between the two items, not opening the third item's line.
        #expect(!between.contains("figure_0732"), "the image's file name is printed: \(between)")
        let figureAt = try #require(between.range(of: ">[Figure]<"))
        let closesAfter = try #require(between.range(of: "</w:p>", range: figureAt.upperBound..<between.endIndex))
        #expect(!between[figureAt.upperBound..<closesAfter.lowerBound].contains("<w:t"),
                "the figure's paragraph must hold nothing after it: \(between)")
        #expect(!between.contains("<w:br w:type=\"page\"/>"), "a <pb/> between two items broke the page: \(between)")
        let text = try await pdfText(model)
        for printed in ["Recommendations:", "By desire and on behalf of the meeting:",
                        "Henry A. Kissinger", "First item text."] {
            #expect(text.contains(printed), "the PDF does not print \"\(printed)\"")
        }
    }

    /// Before "Second item text." the list draws a heading, a salute, two labels, a line break and
    /// two footnote markers, none of it flat text; if any of it advanced the tracker the painted
    /// run would start early.
    @Test("A highlight over a labelled item paints exactly that item's words in DOCX")
    func docxHighlightIgnoresLabelsAndHeadings() async throws {
        let model = try await ListShapeFixtures.renderModel(ListShapeFixtures.everyChild)
        let flat = buildFlatText(from: model)
        let target = "Second item text."
        let range = try #require(flat.range(of: target))
        let start = flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
        let xml = try await docxText(model, highlights: [
            ExportHighlight(startOffset: start, endOffset: start + target.utf16.count, color: .yellow)
        ])
        let runs = xml.matches(of: /<w:highlight w:val="yellow"\/><\/w:rPr><w:t xml:space="preserve">([^<]*)<\/w:t>/)
        let painted = runs.map { String($0.output.1) }.joined()
        #expect(painted == target,
                "the tracker counted text outside the flat text: painted \"\(painted)\"")
    }

    /// PDFKit reads a page's text back but not the rectangles drawn behind it, so this reads the
    /// shading from `bodyAttributedString` — the step the export itself calls.
    @Test("A highlight over a labelled item shades exactly that item's words in PDF")
    @MainActor
    func pdfHighlightIgnoresLabelsAndHeadings() async throws {
        let model = try await ListShapeFixtures.renderModel(ListShapeFixtures.everyChild)
        let flat = buildFlatText(from: model)
        let target = "Second item text."
        let range = try #require(flat.range(of: target))
        let start = flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
        let body = PDFCollectionExporter().bodyAttributedString(
            for: model,
            highlights: [ExportHighlight(startOffset: start, endOffset: start + target.utf16.count, color: .yellow)],
            includeFootnotes: false)
        var painted = ""
        body.enumerateAttribute(PDFCollectionExporter.highlightAttrKey,
                                in: NSRange(location: 0, length: body.length)) { value, range, _ in
            if value != nil { painted += (body.string as NSString).substring(with: range) }
        }
        #expect(painted == target,
                "the tracker counted text outside the flat text: shaded \"\(painted)\"")
        // The body still prints what the tracker skipped. (Label a. carries a footnote marker,
        // so it prints as "a.2 ".)
        for printed in ["Recommendations:", "b. ", "c. ", "Henry A. Kissinger"] {
            #expect(body.string.contains(printed), "the PDF body does not print \"\(printed)\"")
        }
    }

    /// After the last item come a gap and a closer, drawn but not flat text. A highlight on the
    /// paragraph after the list is the one they could drag onto themselves.
    @Test("A highlight after a list's closing children shades exactly its own words in PDF")
    @MainActor
    func pdfHighlightAfterTheListIgnoresItsTrailingChildren() async throws {
        let model = try await ListShapeFixtures.renderModel(ListShapeFixtures.everyChild)
        let flat = buildFlatText(from: model)
        let target = "Closing paragraph."
        let range = try #require(flat.range(of: target))
        let start = flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
        let body = PDFCollectionExporter().bodyAttributedString(
            for: model,
            highlights: [ExportHighlight(startOffset: start, endOffset: start + target.utf16.count, color: .yellow)],
            includeFootnotes: false)
        #expect(body.string.contains("Henry A. Kissinger"), "the closer after the last item must print")
        var painted = ""
        body.enumerateAttribute(PDFCollectionExporter.highlightAttrKey,
                                in: NSRange(location: 0, length: body.length)) { value, range, _ in
            if value != nil { painted += (body.string as NSString).substring(with: range) }
        }
        #expect(painted == target, "the tracker counted the list's closing children: shaded \"\(painted)\"")
    }

    /// The text each Word highlight colour shades, in document order.
    private func docxPainted(_ xml: String) -> [String: String] {
        var painted: [String: String] = [:]
        for match in xml.matches(of: /<w:highlight w:val="([a-z]+)"\/><\/w:rPr><w:t xml:space="preserve">([^<]*)<\/w:t>/) {
            painted[String(match.output.1), default: ""] += String(match.output.2)
        }
        return painted
    }

    /// Exports `model` with one highlight per `(text, colour)` over that text's flat-text range.
    private func docxText(_ model: FRUSDocumentRenderModel,
                          marking marks: [(String, DocumentHighlight.Color)]) async throws -> String {
        let flat = buildFlatText(from: model)
        let highlights = try marks.map { text, color in
            let range = try #require(flat.range(of: text), "\"\(text)\" is not in the flat text")
            let start = flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
            return ExportHighlight(startOffset: start, endOffset: start + text.utf16.count, color: color)
        }
        return try await docxText(model, highlights: highlights)
    }

    /// Outside footnote bodies, 33,572 `<p>`s and 38,372 lists sit directly in an `<item>` in the
    /// corpus. Word printed an item through runs, whose block arm printed nothing and left the
    /// highlight tracker behind, so such an item printed as its bare label and every highlight
    /// after it moved. (A footnote body still prints as one paragraph of runs, and the list
    /// holding such an item prints nothing there: #1414.)
    @Test("An item's own paragraphs and a list nested in an item print in Word, and a highlight after them keeps its words")
    func docxPrintsAnItemsParagraphsAndNestedList() async throws {
        let model = try await ListShapeFixtures.renderModel("""
        <div type="document" xml:id="d1">
          <p>Opening paragraph.</p>
          <list>
            <label>(1)</label>
            <item>First point.</item>
            <label>(2)</label>
            <item><p>Second point, first paragraph.</p><p>Second point, second paragraph.</p></item>
            <label>(3)</label>
            <item>Third point:<list><label>(a)</label><item>Nested point.</item></list></item>
          </list>
          <p>Closing paragraph.</p>
        </div>
        """)
        let xml = try await docxText(model, marking: [("Second point, second paragraph.", .yellow),
                                                      ("Nested point.", .green),
                                                      ("Closing paragraph.", .blue)])
        // The label opens the item's first paragraph; the item's second paragraph is its own,
        // indented as the item is; the nested list is indented a step further.
        let first = try paragraph(containing: "Second point, first paragraph.", in: xml)
        #expect(first.contains(">(2)<") && first.contains("<w:ind w:left=\"360\"/>"), "\(first)")
        let second = try paragraph(containing: "Second point, second paragraph.", in: xml)
        #expect(!second.contains("(2)") && second.contains("<w:ind w:left=\"360\"/>"), "\(second)")
        #expect(try paragraph(containing: "Third point:", in: xml).contains(">(3)<"))
        let nested = try paragraph(containing: "Nested point.", in: xml)
        #expect(nested.contains(">(a)<") && nested.contains("<w:ind w:left=\"720\"/>"), "\(nested)")
        #expect(docxPainted(xml) == ["yellow": "Second point, second paragraph.",
                                     "green": "Nested point.", "cyan": "Closing paragraph."],
                "a highlight shaded the wrong words: \(docxPainted(xml))")
    }

    /// Outside footnote bodies, 53,759 lists sit directly in a `<p>` and 91,332 `<p>`s in a
    /// `<quote>` inside one. Word cannot put either inside a paragraph, so a body paragraph is
    /// split around them — and the words after them, in the same `<p>` and after it, keep their
    /// highlights. A footnote body is not split: it still prints as one paragraph of runs, so a
    /// list inside it, or a paragraph quoted inside the note's own `<p>`, prints nothing (#1414).
    /// (A paragraph quoted directly in the note, with no `<p>` of the note's around it, prints,
    /// run into the note's one paragraph.)
    @Test("A list or quoted paragraphs inside a paragraph print in Word, and highlights after them keep their words")
    func docxPrintsBlocksInsideAParagraph() async throws {
        let model = try await ListShapeFixtures.renderModel("""
        <div type="document" xml:id="d1">
          <p>The points were these: <list>
              <label>(1)</label><item>First point.</item>
              <label>(2)</label><item>Second point.</item>
            </list> and nothing more.</p>
          <p>He wrote: <quote><p>Quoted first.</p><p>Quoted second.</p></quote></p>
          <p>Before a bare figure <figure/> and after it.</p>
          <p>Closing paragraph.</p>
        </div>
        """)
        let xml = try await docxText(model, marking: [("Second point.", .yellow), ("nothing more.", .green),
                                                      ("Quoted second.", .blue), ("Closing paragraph.", .pink)])
        let opening = try paragraph(containing: "The points were these:", in: xml)
        #expect(!opening.contains("First point."), "the list must be split out of the paragraph: \(opening)")
        for (label, words) in [("(1)", "First point."), ("(2)", "Second point.")] {
            #expect(try paragraph(containing: words, in: xml).contains(">\(label)<"), "\(label) is not beside \(words)")
        }
        let after = try paragraph(containing: "nothing more.", in: xml)
        #expect(!after.contains("Second point."), "the words after the list must open a paragraph of their own: \(after)")
        #expect(!(try paragraph(containing: "Quoted second.", in: xml)).contains("Quoted first."),
                "each quoted paragraph is a paragraph")
        // A figure with no graphic prints nothing, so it must not split its paragraph in two.
        #expect(try paragraph(containing: "Before a bare figure", in: xml).contains("and after it."),
                "a block that prints nothing split its paragraph")
        #expect(docxPainted(xml) == ["yellow": "Second point.", "green": "nothing more.",
                                     "cyan": "Quoted second.", "magenta": "Closing paragraph."],
                "a highlight shaded the wrong words: \(docxPainted(xml))")
    }

    /// A paragraph a split opens begins with its words (#1371 review, round 2). Whitespace
    /// normalisation keeps one space where the TEI had whitespace before a text node, so the words
    /// after a list or a quote in a `<p>` begin with it (" thereafter", " then"); opening a Word
    /// paragraph of their own, it printed as a visible indent. The exporter trims it from the
    /// paragraph's first run only, after the tracker has counted it: a highlight on the first word
    /// after the block, or one that starts on the trimmed space itself, shades exactly its words,
    /// and the highlight after both still keeps its own.
    @Test("The words after a block that splits a paragraph open their Word paragraph without a leading space, and their highlights keep their words")
    func docxTrimsTheSpaceThatOpensASplitParagraph() async throws {
        let model = try await ListShapeFixtures.renderModel("""
        <div type="document" xml:id="d1">
          <p>The points were these: <list>
              <label>(1)</label><item>First point.</item>
            </list> thereafter nothing more.</p>
          <p>He wrote: <quote><p>Quoted words.</p></quote> then stopped short.</p>
          <p>Closing paragraph.</p>
        </div>
        """)
        // "thereafter" is the first word after the list; " then" starts on the space itself.
        let xml = try await docxText(model, marking: [("thereafter", .yellow), (" then", .green),
                                                      ("Closing paragraph.", .blue)])
        // Checked first: a tracker out of step splits the words the lookups below search for.
        #expect(docxPainted(xml) == ["yellow": "thereafter", "green": "then", "cyan": "Closing paragraph."],
                "a highlight shaded the wrong words: \(docxPainted(xml))")
        func printed(_ para: String) -> String {
            para.matches(of: /<w:t(?: xml:space="preserve")?>([^<]*)<\/w:t>/).map { String($0.output.1) }.joined()
        }
        let afterList = printed(try paragraph(containing: "nothing more.", in: xml))
        #expect(afterList == "thereafter nothing more.", "the paragraph after the list prints \"\(afterList)\"")
        let afterQuote = printed(try paragraph(containing: "stopped short.", in: xml))
        #expect(afterQuote == "then stopped short.", "the paragraph after the quote prints \"\(afterQuote)\"")
        // Only a split paragraph's opening space goes: the paragraph before the block keeps the
        // space it ends on, and the spaces between words stay. That paragraph opens on a word in
        // this fixture, so nothing here would see a trim of a leading space of its own.
        let before = printed(try paragraph(containing: "The points were these:", in: xml))
        #expect(before == "The points were these: ", "the paragraph before the list prints \"\(before)\"")
        #expect(!xml.contains("<w:t xml:space=\"preserve\"></w:t>"), "a run that held only the space printed empty")
    }

    /// Outside footnote bodies, a table cell directly holds a `<p>`, a list or a table 1,136 times
    /// in the corpus. A Word cell may hold several paragraphs and a table, but must end in a paragraph.
    @Test("A cell's paragraphs, list and nested table print in Word, and a highlight after the table keeps its words")
    func docxPrintsBlocksInsideATableCell() async throws {
        let model = try await ListShapeFixtures.renderModel("""
        <div type="document" xml:id="d1">
          <table><row><cell>Plain cell</cell><cell><p>Cell paragraph.</p><list><item>Cell item.</item></list></cell><cell><table><row><cell>Inner cell</cell></row></table></cell></row></table>
          <p>Closing paragraph.</p>
        </div>
        """)
        let xml = try await docxText(model, marking: [("Cell item.", .yellow), ("Closing paragraph.", .green)])
        for printed in ["Plain cell", "Cell paragraph.", "Cell item.", "Inner cell"] {
            #expect(xml.contains(printed), "the table does not print \(printed)")
        }
        #expect(xml.contains("</w:tbl>\n<w:p/></w:tc>"), "a cell ending in a table must still end in a paragraph")
        #expect(docxPainted(xml) == ["yellow": "Cell item.", "green": "Closing paragraph."],
                "a highlight shaded the wrong words: \(docxPainted(xml))")
    }

    @Test("A label with no item after it prints in DOCX, in a paragraph after the list")
    func docxPrintsATrailingLabel() async throws {
        let model = try await ListShapeFixtures.renderModel("""
        <div type="document" xml:id="d1">
          <list><label>1.</label><item>One.</item><label>2.</label></list>
        </div>
        """)
        let xml = try await docxText(model)
        let para = try paragraph(containing: ">2.<", in: xml)
        #expect(!para.contains("One."), "the dangling label must print in a paragraph of its own: \(para)")
    }
}

// MARK: - TableCaptionExportTests (#1495)

/// A table's printed caption, and a footnote in it, in the Word, PDF and HTML exports (#1495).
///
/// The converter dropped a `<table>`'s `<head>`, so no export printed the caption — `Millions of Dollars`, the unit of
/// every figure below it in `frus1951-54Iran/d355` — and footnote 7 of `frus1977-80v04/d71`, which sits in its table's
/// caption, vanished from every format with its reference. The caption is printed text but not flat text, so each test
/// that paints a highlight checks the painted words are exactly the cell's: a caption counted by a highlight tracker
/// would shade every later highlight in the document 19 characters out of place. The footnote-story case — the
/// corpus's one captioned table in a note — is `FootnoteBlockDocxTests.noteOpeningWithATablePrintsItsNumberFirst`,
/// over #1414's own copy of that note (`FootnoteBlockFixtures.opensWithTable`).
///
/// Every test exports corpus markup (`TableCaptionFixtures`) through the real exporter; the suite runs on any
/// destination. What PDFKit's text cannot show — the face a caption is set in, where a line ends, a raised marker —
/// is read from `bodyAttributedString`, the step the PDF export itself calls.
@Suite("A table's caption and the footnote in it print in Word, PDF and the HTML export (#1495)")
struct TableCaptionExportTests {

    /// Exports `model` as one collection document and returns the DOCX package bytes as text — the exporter writes the
    /// package stored (uncompressed), so its parts are searchable in the archive bytes.
    private func docxPackage(_ model: FRUSDocumentRenderModel,
                             highlights: [ExportHighlight] = []) async throws -> String {
        let doc = CollectionExportDocument(
            documentId: model.documentId, volumeId: "frus1977-80v04", sortOrder: 1,
            title: "Table caption fixture", bodyText: "", renderModel: model, highlights: highlights)
        var options = CollectionExportOptions()
        options.applyHighlights = !highlights.isEmpty
        // A name of its own: the tests run in parallel, and each writes a file named after its collection.
        let url = try await DocxCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Captions \(UUID().uuidString)", note: nil),
            items: [.document(doc)], options: options)
        defer { try? FileManager.default.removeItem(at: url) }
        return String(decoding: try Data(contentsOf: url), as: UTF8.self)
    }

    /// The part of `package` running from `open` through `close`.
    private func part(_ package: String, from open: String, through close: String) throws -> String {
        let start = try #require(package.range(of: open), "the package has no \(open)")
        let end = try #require(package.range(of: close, range: start.upperBound..<package.endIndex))
        return String(package[start.lowerBound..<end.upperBound])
    }

    /// The `<w:p>…</w:p>` paragraph of `xml` that contains `needle`.
    private func paragraph(containing needle: String, in xml: String) throws -> String {
        let hit = try #require(xml.range(of: needle), "\"\(needle)\" is not in the part")
        let open = try #require(xml.range(of: "<w:p>", options: .backwards, range: xml.startIndex..<hit.lowerBound))
        let close = try #require(xml.range(of: "</w:p>", range: hit.upperBound..<xml.endIndex))
        return String(xml[open.lowerBound..<close.upperBound])
    }

    /// The UTF-16 flat-text range of d355's first cell that holds words — what a reader's highlight over it stores.
    private func firstCellHighlight(_ model: FRUSDocumentRenderModel) throws -> (ExportHighlight, String) {
        let flat = buildFlatText(from: model)
        let target = "Year Ending March 20, 1950"
        let range = try #require(flat.range(of: target))
        let start = flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
        return (ExportHighlight(startOffset: start, endOffset: start + target.utf16.count, color: .yellow), target)
    }

    @Test("Word prints d71's caption as an italic paragraph before its table, kept with it, holding footnote 7's reference")
    func docxPrintsTheCaptionAndItsNote() async throws {
        let model = try await ListShapeFixtures.renderModel(TableCaptionFixtures.d71)
        let package = try await docxPackage(model)
        let body = try part(package, from: "<w:body>", through: "</w:body>")
        let caption = try paragraph(containing: "Table 1 Weapons Allocation Priorities", in: body)
        #expect(caption.contains("<w:keepNext/>"), "the caption must be kept with its table: \(caption)")
        #expect(caption.contains("<w:i/>"), "the caption prints in italics, as history.state.gov prints it: \(caption)")
        // Its own paragraph, outside the table and closed before the table opens.
        let captionAt = try #require(body.range(of: caption))
        let before = body[..<captionAt.lowerBound]
        #expect(before.components(separatedBy: "<w:tbl>").count == before.components(separatedBy: "</w:tbl>").count,
                "the caption printed inside a table")
        let tableAt = try #require(body.range(of: "<w:tbl>", range: captionAt.upperBound..<body.endIndex))
        let cellAt = try #require(body.range(of: "Day-to-day alert"))
        #expect(captionAt.upperBound <= tableAt.lowerBound && tableAt.upperBound <= cellAt.lowerBound,
                "the caption must come before the table and the table's rows after it")

        // Footnote 7 is a Word footnote, referenced from the caption, between 6 and 8.
        let reference = try #require(caption.firstMatch(of: /<w:footnoteReference w:customMarkFollows="1" w:id="([0-9]+)"\/>/),
                                     "the caption carries no footnote reference: \(caption)")
        let footnotes = try part(package, from: "<w:footnotes ", through: "</w:footnotes>")
        let note = try part(footnotes, from: "<w:footnote w:id=\"\(reference.output.1)\">", through: "</w:footnote>")
        #expect(note.contains("Brzezinski added the columns labeled"), "the caption's reference names the wrong note: \(note)")
        let ids = body.matches(of: /<w:footnoteReference w:customMarkFollows="1" w:id="([0-9]+)"\/>/).compactMap { Int($0.output.1) }
        #expect(ids == ids.sorted() && ids.count == 4, "the document's four references must run in order: \(ids)")
    }

    @Test("A highlight over a captioned table's first words paints exactly those words in Word")
    func docxHighlightIgnoresTheCaption() async throws {
        let model = try await ListShapeFixtures.renderModel(TableCaptionFixtures.d355)
        let (highlight, target) = try firstCellHighlight(model)
        let package = try await docxPackage(model, highlights: [highlight])
        // A Bool, so a failure does not print the whole package.
        let printsCaption = package.contains("Millions of Dollars")
        #expect(printsCaption, "Word does not print d355's caption")
        let runs = package.matches(of: /<w:highlight w:val="yellow"\/><\/w:rPr><w:t xml:space="preserve">([^<]*)<\/w:t>/)
        let painted = runs.map { String($0.output.1) }.joined()
        #expect(painted == target, "the tracker counted text outside the flat text: painted \"\(painted)\"")
    }

    /// 91 `<lb/>`s break the corpus's captions into printed lines; ve07 d85's breaks its into a title, a span and a
    /// unit. `inlineRunsXML` prints a `.lineBreak` as `<w:br/>`, so a caption that lost its breaks would run the three
    /// together while every other Word test still passed.
    @Test("Word keeps ve07 d85's three printed lines in one caption paragraph, note a's reference after the title")
    func docxBreaksAMultiLineCaption() async throws {
        let model = try await ListShapeFixtures.renderModel(TableCaptionFixtures.ve07d85)
        let body = try part(try await docxPackage(model), from: "<w:body>", through: "</w:body>")
        let caption = try paragraph(containing: "PAKISTAN: FOREIGN AID BY COUNTRY", in: body)
        let missing = ListShapeFixtures.firstOutOfOrder(
            ["PAKISTAN: FOREIGN AID BY COUNTRY", "<w:footnoteReference ", "<w:br/>", "1948–1969", "<w:br/>",
             "(billion US dollars)"], in: caption)
        #expect(missing == nil, "\"\(missing ?? "")\" is missing from the caption's paragraph, or out of order: \(caption)")
        #expect(caption.components(separatedBy: "<w:br/>").count - 1 == 2,
                "the caption's two line breaks, and no more, must print: \(caption)")
    }

    /// The PostScript names of the faces `body` sets over `range` — the exporter's `CTFont`s, read as it writes them.
    private func faces(in body: NSAttributedString, over range: NSRange) -> Set<String> {
        var names = Set<String>()
        body.enumerateAttribute(NSAttributedString.Key(kCTFontAttributeName as String), in: range) { value, _, _ in
            guard let value, CFGetTypeID(value as AnyObject) == CTFontGetTypeID() else {
                names.insert("no font")
                return
            }
            names.insert(CTFontCopyPostScriptName(unsafeDowncast(value as AnyObject, to: CTFont.self)) as String)
        }
        return names
    }

    /// PDFKit reads a page's text back but not the face that set it, nor whether a line ended where the exporter
    /// ended it or where the page wrapped it, so this reads `bodyAttributedString` — the step the export itself calls.
    @Test("PDF sets d71's caption in italics on a line of its own above its rows, footnote 7's marker raised at its end")
    @MainActor
    func pdfSetsTheCaptionOnALineOfItsOwn() async throws {
        let model = try await ListShapeFixtures.renderModel(TableCaptionFixtures.d71)
        let body = PDFCollectionExporter().bodyAttributedString(for: model, highlights: [], includeFootnotes: false)
        let text = body.string as NSString
        let lines = body.string.components(separatedBy: "\n")
        let at = try #require(lines.firstIndex { $0.contains("Table 1 Weapons Allocation Priorities") },
                              "the PDF body does not print d71's caption: \(lines)")
        #expect(lines[at] == "Table 1 Weapons Allocation Priorities7",
                "the caption and its marker must make a line of their own: \(lines[at].debugDescription)")
        #expect(lines.indices.contains(at + 1) && lines[at + 1].contains("Current Policy"),
                "the table's first row must follow the caption's line: \(lines)")

        let caption = text.range(of: "Table 1 Weapons Allocation Priorities")
        #expect(faces(in: body, over: caption) == ["Helvetica-Oblique"],
                "the caption must print in italics, as history.state.gov prints it: \(faces(in: body, over: caption))")
        let cell = text.range(of: "Day-to-day alert")
        #expect(faces(in: body, over: cell) == ["Helvetica"],
                "a cell prints upright, so the caption's face is its own: \(faces(in: body, over: cell))")
        let marker = NSMaxRange(caption)
        #expect(marker < text.length && text.substring(with: NSRange(location: marker, length: 1)) == "7",
                "footnote 7's marker must follow the caption's words")
        let raised = marker < text.length
            ? body.attribute(NSAttributedString.Key(kCTSuperscriptAttributeName as String), at: marker,
                             effectiveRange: nil) as? NSNumber
            : nil
        #expect(raised?.intValue == 1, "footnote 7's marker must print raised, as a marker: \(String(describing: raised))")
    }

    /// The PDF's twin of `CollectionRenderingPinTests.structuredSummaryFields` (2026-10-31): a structured summary
    /// prints a line a field, each label bold, where it printed its stored JSON. PDFKit reads no face back, so this
    /// reads `summaryAttributedString`, the step the summary body and the headnote both call.
    @Test("PDF prints a structured summary a line a field, each label bold, and a prose summary as stored")
    @MainActor
    func pdfPrintsAStructuredSummarysFields() {
        let schema = StructuredSummarySchema(fields: [.init(name: "Subject", description: ""),
                                                      .init(name: "KeyDecision", description: "")])
        let exporter = PDFCollectionExporter()
        let headnote = exporter.summaryAttributedString(#"{"KeyDecision": "It stands.", "Subject": "Cuba."}"#,
                                                        format: .structured(schema: schema),
                                                        fontSize: 10, italic: true, gray: 0.15)
        #expect(headnote.string == "Subject: Cuba.\nKey Decision: It stands.")
        let text = headnote.string as NSString
        #expect(faces(in: headnote, over: text.range(of: "Subject:")) == ["Helvetica-BoldOblique"])
        #expect(faces(in: headnote, over: text.range(of: "Key Decision:")) == ["Helvetica-BoldOblique"])
        #expect(faces(in: headnote, over: text.range(of: " It stands.")) == ["Helvetica-Oblique"])

        let body = exporter.summaryAttributedString(#"{"Subject": "Cuba."}"#, format: .structured(schema: schema),
                                                    fontSize: 10, italic: false, gray: 0)
        #expect(faces(in: body, over: (body.string as NSString).range(of: "Subject:")) == ["Helvetica-Bold"])

        let prose = exporter.summaryAttributedString(#"{"Subject": "Cuba."}"#, format: .general,
                                                     fontSize: 10, italic: false, gray: 0)
        #expect(prose.string == #"{"Subject": "Cuba."}"#, "a summary written as prose prints as it is stored")
        #expect(faces(in: prose, over: NSRange(location: 0, length: prose.length)) == ["Helvetica"])
    }

    /// The PDF's twin of `docxBreaksAMultiLineCaption`: `inlineAttributedString` sets a `.lineBreak` as a newline.
    @Test("PDF prints ve07 d85's three-line caption as three lines above its rows, note a's marker after the title")
    @MainActor
    func pdfBreaksAMultiLineCaption() async throws {
        let model = try await ListShapeFixtures.renderModel(TableCaptionFixtures.ve07d85)
        let body = PDFCollectionExporter().bodyAttributedString(for: model, highlights: [], includeFootnotes: false)
        let lines = body.string.components(separatedBy: "\n")
        let title = try #require(lines.firstIndex { $0.hasPrefix("PAKISTAN: FOREIGN AID BY COUNTRY") },
                                 "the PDF body does not print ve07 d85's caption: \(lines)")
        #expect(Array(lines[title...].prefix(3)) == ["PAKISTAN: FOREIGN AID BY COUNTRYa", "1948–1969", "(billion US dollars)"],
                "the caption must print its three lines as the volume broke them: \(lines)")
        #expect(lines.indices.contains(title + 3) && lines[title + 3].contains("Authorized"),
                "the table's first row must follow the caption's last line: \(lines)")
    }

    @Test("PDF prints d71's caption above its rows, and footnote 7 among the footnotes")
    func pdfPrintsTheCaptionAndItsNote() async throws {
        let model = try await ListShapeFixtures.renderModel(TableCaptionFixtures.d71)
        let doc = CollectionExportDocument(
            documentId: model.documentId, volumeId: "frus1977-80v04", sortOrder: 1,
            title: "Table caption fixture", bodyText: "", renderModel: model)
        let url = try await PDFCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Captions \(UUID().uuidString)", note: nil), items: [.document(doc)])
        defer { try? FileManager.default.removeItem(at: url) }
        let pdf = try #require(PDFDocument(data: try Data(contentsOf: url)))
        let text = (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n")
        let missing = ListShapeFixtures.firstOutOfOrder(
            ["as follows:", "Table 1 Weapons Allocation Priorities", "Day-to-day alert", "1. Recovery resources",
             "relegating recovery resources", "6. See", "7. Brzezinski added the columns", "8. Brzezinski drew"], in: text)
        #expect(missing == nil, "\"\(missing ?? "")\" is missing from the PDF, or out of order: \(text)")
    }

    /// PDFKit reads a page's text back but not the rectangles drawn behind it, so this reads the shading from
    /// `bodyAttributedString` — the step the export itself calls.
    @Test("A highlight over a captioned table's first words shades exactly those words in PDF")
    @MainActor
    func pdfHighlightIgnoresTheCaption() async throws {
        let model = try await ListShapeFixtures.renderModel(TableCaptionFixtures.d355)
        let (highlight, target) = try firstCellHighlight(model)
        let body = PDFCollectionExporter().bodyAttributedString(for: model, highlights: [highlight],
                                                                 includeFootnotes: false)
        #expect(body.string.contains("Millions of Dollars"), "the PDF body does not print d355's caption")
        var painted = ""
        body.enumerateAttribute(PDFCollectionExporter.highlightAttrKey,
                                in: NSRange(location: 0, length: body.length)) { value, range, _ in
            if value != nil { painted += (body.string as NSString).substring(with: range) }
        }
        #expect(painted == target, "the tracker counted text outside the flat text: shaded \"\(painted)\"")
    }

    @Test("The HTML export prints d71's caption and footnote 7, and a highlight over d355's first cell marks exactly its words")
    @MainActor
    func htmlExportPrintsTheCaption() async throws {
        let d71 = try await ListShapeFixtures.renderModel(TableCaptionFixtures.d71)
        let doc = CollectionExportDocument(
            documentId: d71.documentId, volumeId: "frus1977-80v04", sortOrder: 1,
            title: "Table caption fixture", bodyText: "", renderModel: d71)
        let url = try await HTMLCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Captions \(UUID().uuidString)", note: nil), items: [.document(doc)],
            options: CollectionExportOptions())
        defer { try? FileManager.default.removeItem(at: url) }
        let html = try String(contentsOf: url, encoding: .utf8)
        let missing = ListShapeFixtures.firstOutOfOrder(
            ["Table 1 Weapons Allocation Priorities", "Day-to-day alert", "Brzezinski added the columns labeled"], in: html)
        #expect(missing == nil, "\"\(missing ?? "")\" is missing from the HTML export, or out of order")
        #expect(html.contains(".frus-table > caption"), "the export's stylesheet does not style the caption")

        // The export injects highlights by walking the serialized HTML; the caption is data-skip, so it is not counted.
        let d355 = try await ListShapeFixtures.renderModel(TableCaptionFixtures.d355)
        let (highlight, target) = try firstCellHighlight(d355)
        let marked = FRUSRenderNodeHTMLSerializer().serialize(d355, includeFootnotes: true, highlights: [highlight])
        #expect(marked.contains("Millions of Dollars"), "the serializer does not print d355's caption")
        let painted = marked.matches(of: /<mark class="hl-yellow">([^<]*)<\/mark>/).map { String($0.output.1) }.joined()
        #expect(painted == target, "the injection counted text outside the flat text: marked \"\(painted)\"")
    }
}

// MARK: - FigureExportTests (#1516)

/// A figure's printed head and paragraphs, and the place of its image, in the Word and PDF exports (#1516).
///
/// Both exporters printed the image's file name — `[figure_1162]` in PDF, `[Figure: figure_1162]` in Word — and
/// dropped the figure's own text, as the reader did. These tests export corpus markup (`FigureFixtures`) with no image
/// on the device, so each figure that names one prints the placeholder; `FigureImageExportTests` below embeds real
/// image bytes. The PDF cases read `bodyAttributedString`, the step the export itself calls, because PDFKit reads a
/// page's text back but not where a line ends.
@Suite("A figure's head, paragraphs and placeholder print in Word and PDF, never its file name (#1516)")
struct FigureExportTests {

    /// Exports `model` as one collection document and returns the DOCX package bytes as text — the exporter writes the
    /// package stored (uncompressed), so its parts are searchable in the archive bytes.
    @MainActor
    static func docxPackage(_ model: FRUSDocumentRenderModel, volumeId: String,
                            exporter: DocxCollectionExporter = DocxCollectionExporter(),
                            highlights: [ExportHighlight] = []) async throws -> String {
        let doc = CollectionExportDocument(
            documentId: model.documentId, volumeId: volumeId, sortOrder: 1,
            title: "Fixture document", bodyText: "", renderModel: model, highlights: highlights)
        var options = CollectionExportOptions()
        options.applyHighlights = !highlights.isEmpty
        // A name of its own: the tests run in parallel, and each writes a file named after its collection.
        let url = try await exporter.export(
            metadata: CollectionExportMetadata(name: "Export \(UUID().uuidString)", note: nil),
            items: [.document(doc)], options: options)
        defer { try? FileManager.default.removeItem(at: url) }
        return String(decoding: try Data(contentsOf: url), as: UTF8.self)
    }

    /// `word/document.xml`'s body in `package`.
    static func body(of package: String) throws -> String {
        let start = try #require(package.range(of: "<w:body>"), "the package has no <w:body>")
        let end = try #require(package.range(of: "</w:body>", range: start.upperBound..<package.endIndex))
        return String(package[start.lowerBound..<end.upperBound])
    }

    /// The text of each `<w:p>` of `xml` that prints any, in order.
    static func paragraphTexts(_ xml: String) -> [String] {
        xml.matches(of: /<w:p>[\s\S]*?<\/w:p>|<w:p\/>/).map { paragraph in
            paragraph.output.matches(of: /<w:t(?: xml:space="preserve")?>([^<]*)<\/w:t>/)
                .map { String($0.output.1) }.joined()
        }.filter { !$0.isEmpty }
    }

    /// The printed lines of a PDF body, each with its whitespace collapsed, empty lines left out.
    static func lines(_ body: NSAttributedString) -> [String] {
        body.string.components(separatedBy: "\n")
            .map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
            .filter { !$0.isEmpty }
    }

    @Test("PDF prints d587's map titles on lines of their own above the placeholder, then the table's rows")
    @MainActor
    func pdfPrintsTheHeadAndThePlaceholder() async throws {
        let model = try await ListShapeFixtures.renderModel(FigureFixtures.d587)
        let body = PDFCollectionExporter().bodyAttributedString(for: model, highlights: [], includeFootnotes: false)
        let lines = Self.lines(body)
        let title = try #require(lines.firstIndex(of: "Locations at Which Military Air Transit Rights Are Desired"),
                                 "the map's title must make a line of its own: \(lines)")
        #expect(Array(lines[title...].prefix(3)) == ["Locations at Which Military Air Transit Rights Are Desired",
                                                     "[Figure]", "Location | Rights desired"], "\(lines)")
        #expect(lines.contains("Revised, 21 January 1946"), "the head's line break was lost: \(lines)")
        #expect(!body.string.contains("figure_116"), "an image's file name is printed: \(lines)")
    }

    @Test("PDF prints d289's captions under the placeholder, a mark in a cell inside its row, and nothing for an empty figure")
    @MainActor
    func pdfPrintsCaptionsInlineFiguresAndNothingForAnEmptyOne() async throws {
        let exporter = PDFCollectionExporter()
        let d289 = Self.lines(exporter.bodyAttributedString(
            for: try await ListShapeFixtures.renderModel(FigureFixtures.d289), highlights: [], includeFootnotes: false))
        let first = try #require(d289.firstIndex(of: "[Figure]"), "\(d289)")
        #expect(Array(d289[first...].prefix(4)) == ["[Figure]", "Secretary of State Dean Acheson", "[Figure]",
                                                    "W. Averell Harriman"], "\(d289)")

        let d178 = Self.lines(exporter.bodyAttributedString(
            for: try await ListShapeFixtures.renderModel(FigureFixtures.d178), highlights: [], includeFootnotes: false))
        #expect(d178 == ["Jan. 11 | 1 piece of bacon (short fat backs). | Case [Figure] 17"], "\(d178)")

        let d143 = Self.lines(exporter.bodyAttributedString(
            for: try await ListShapeFixtures.renderModel(FigureFixtures.d143), highlights: [], includeFootnotes: false))
        #expect(d143.count == 1 && d143[0].contains("the characters “to correspond officially” should be used"), "\(d143)")
        #expect(!d143.joined().contains("[Figure]"), "an empty figure printed a placeholder: \(d143)")
    }

    @Test("Word prints d587's map titles, the placeholder and no file name, and a mark in a cell inside the cell's paragraph")
    func docxPrintsTheHeadAndThePlaceholder() async throws {
        let package = try await Self.docxPackage(
            try await ListShapeFixtures.renderModel(FigureFixtures.d587), volumeId: "frus1946v01")
        let paragraphs = Self.paragraphTexts(try Self.body(of: package))
        let title = try #require(
            paragraphs.firstIndex(of: "Locations at Which Military Air Transit Rights Are Desired"),
            "the map's title must make a paragraph of its own: \(paragraphs)")
        #expect(Array(paragraphs[title...].prefix(3)) == ["Locations at Which Military Air Transit Rights Are Desired",
                                                          "[Figure]", "Location"], "\(paragraphs)")
        let printsAFileName = package.contains("figure_116")
        #expect(!printsAFileName, "an image's file name is printed: \(paragraphs)")

        let cell = Self.paragraphTexts(try Self.body(of: try await Self.docxPackage(
            try await ListShapeFixtures.renderModel(FigureFixtures.d178), volumeId: "frus1897")))
        #expect(cell.contains("Case [Figure] 17"), "the mark must stay inside its cell's paragraph: \(cell)")
    }

    @Test("Word prints d289's captions under the placeholder, and nothing for an empty figure")
    func docxPrintsCaptionsAndNothingForAnEmptyFigure() async throws {
        let d289 = Self.paragraphTexts(try Self.body(of: try await Self.docxPackage(
            try await ListShapeFixtures.renderModel(FigureFixtures.d289), volumeId: "frus1951v03p1")))
        let first = try #require(d289.firstIndex(of: "[Figure]"), "\(d289)")
        #expect(Array(d289[first...].prefix(4)) == ["[Figure]", "Secretary of State Dean Acheson", "[Figure]",
                                                    "W. Averell Harriman"], "\(d289)")

        let d143 = Self.paragraphTexts(try Self.body(of: try await Self.docxPackage(
            try await ListShapeFixtures.renderModel(FigureFixtures.d143), volumeId: "frus1881")))
        let sentence = try #require(d143.first { $0.contains("the characters") }, "\(d143)")
        #expect(sentence.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            .contains("the characters “to correspond officially” should be used"),
                "an empty figure split its sentence: \(d143)")
        #expect(!d143.joined().contains("Figure"), "an empty figure printed a placeholder: \(d143)")
    }
}

// MARK: - FigureImageExportTests (#1516)

/// A figure's image embedded in the PDF, Word and HTML exports, from a figure store of the
/// test's own (#1516, owner decision D3 option (f)4), and the export's fetch of the images that
/// are not on the device.
///
/// What PDFKit cannot read back — whether an image was drawn, and where — is read from the page
/// itself, rendered to pixels: the fixture image is one flat red, which no text or rule on the
/// page is. Each test exports corpus markup (`FigureFixtures`) through the real exporter; the
/// suite runs on any iOS destination.
@Suite("A figure's image is embedded in PDF, Word and the HTML export, and an export fetches the ones it lacks (#1516)")
@MainActor
struct FigureImageExportTests {

    private static let map = FigureImageName(volumeId: "frus1946v01", graphic: "figure_1162")

    /// d587 converted as the resolver converts it: in its volume.
    private func d587() async throws -> FRUSDocumentRenderModel {
        try await ListShapeFixtures.renderModel(
            FigureFixtures.d587, converter: ASTToRenderNodeConverter(volumeId: "frus1946v01"))
    }

    /// The character index of each image in `body`, with the box it carries.
    private func images(in body: NSAttributedString) -> [(index: Int, box: PDFCollectionExporter.FigureImageBox)] {
        var found: [(Int, PDFCollectionExporter.FigureImageBox)] = []
        body.enumerateAttribute(PDFCollectionExporter.figureImageAttrKey,
                                in: NSRange(location: 0, length: body.length)) { value, range, _ in
            if let box = value as? PDFCollectionExporter.FigureImageBox { found.append((range.location, box)) }
        }
        return found
    }

    @Test("PDF sets the image under its head at two pixels to the point, and the placeholder for the two that are absent")
    func pdfSetsTheImageUnderItsHead() async throws {
        try await FigureTestImages.withLibrary { library in
            #expect(library.store(try FigureTestImages.png(width: 300, height: 200),
                                  volumeId: "frus1946v01", fileName: "figure_1162.png"))
            let exporter = PDFCollectionExporter()
            exporter.figureImages = FigureImageStore(library: library)
            let body = exporter.bodyAttributedString(for: try await d587(), highlights: [], includeFootnotes: false)
            let found = images(in: body)
            #expect(found.count == 1, "one of d587's three images is on the device")
            let image = try #require(found.first)
            #expect(image.box.size == CGSize(width: 150, height: 100))
            #expect(image.box.image.width == 300 && image.box.image.height == 200)
            // On a line of its own, between the head and the table's first row.
            let lines = body.string.components(separatedBy: "\n")
            let at = try #require(lines.firstIndex(of: "\u{FFFC}"), "the image is not on a line of its own: \(lines)")
            #expect(lines[at - 1] == "Locations at Which Military Air Transit Rights Are Desired")
            #expect(lines[at + 1] == "Location | Rights desired")
            #expect(FigureExportTests.lines(body).filter { $0 == "[Figure]" }.count == 2)
            // The run delegate reserves the image's place: the line it sits on is as tall as it is.
            let frame = CTFramesetterCreateFrame(
                CTFramesetterCreateWithAttributedString(body), CFRangeMake(0, 0),
                CGPath(rect: CGRect(x: 0, y: 0, width: 468, height: 4_000), transform: nil), nil)
            let line = try #require((CTFrameGetLines(frame) as? [CTLine])?.first {
                let range = CTLineGetStringRange($0)
                return range.location <= image.index && image.index < range.location + range.length
            })
            var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
            let width = CTLineGetTypographicBounds(line, &ascent, &descent, &leading)
            #expect(ascent >= 100 && ascent < 104, "the image's line is \(ascent) points tall")
            #expect(width >= 150 && width < 154, "the image's line is \(width) points wide")
        }
    }

    @Test("An image larger than the page prints scaled to fit it, keeping its shape, and never taller than a page's text")
    func pdfFitsALargeImage() {
        // A page's scan: 3,000 by 4,000 pixels is 1,500 by 2,000 points at two pixels to the point.
        let tall = PDFCollectionExporter.figureDisplaySize(pixelWidth: 3_000, pixelHeight: 4_000)
        #expect(abs(tall.height - 560) < 0.01 && abs(tall.width - 420) < 0.01, "\(tall)")
        let wide = PDFCollectionExporter.figureDisplaySize(pixelWidth: 4_000, pixelHeight: 1_000)
        #expect(abs(wide.width - 468) < 0.01 && abs(wide.height - 117) < 0.01, "\(wide)")
        // A small mark keeps its size: it is not enlarged to the column.
        #expect(PDFCollectionExporter.figureDisplaySize(pixelWidth: 60, pixelHeight: 40) == CGSize(width: 30, height: 20))
    }

    /// The red pixels of `page`, rendered at one pixel to the point: how many, and the box they fill
    /// in the page's own coordinates (origin at its lower left).
    private func redPixels(of page: PDFPage) throws -> (count: Int, bounds: CGRect) {
        let width = 612, height = 792
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        page.draw(with: .mediaBox, to: context)
        let stride = context.bytesPerRow
        let pixels = try #require(context.data).bindMemory(to: UInt8.self, capacity: stride * height)
        var count = 0
        var minX = width, maxX = -1, minY = height, maxY = -1
        for row in 0..<height {
            for column in 0..<width {
                let i = row * stride + column * 4
                guard pixels[i] > 200, pixels[i + 1] < 70, pixels[i + 2] < 70 else { continue }
                count += 1
                // The bitmap's first row is the page's top.
                let y = height - 1 - row
                minX = min(minX, column); maxX = max(maxX, column)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard count > 0 else { return (0, .null) }
        return (count, CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1))
    }

    @Test("The exported PDF draws the image on the page, in the text column, and its head above it")
    func pdfDrawsTheImage() async throws {
        try await FigureTestImages.withLibrary { library in
            #expect(library.store(try FigureTestImages.png(width: 300, height: 200),
                                  volumeId: "frus1946v01", fileName: "figure_1162.png"))
            let model = try await d587()
            func export(with store: FigureImageStore) async throws -> PDFDocument {
                let exporter = PDFCollectionExporter()
                exporter.figureImages = store
                let doc = CollectionExportDocument(
                    documentId: model.documentId, volumeId: "frus1946v01", sortOrder: 1,
                    title: "Fixture document", bodyText: "", renderModel: model)
                let url = try await exporter.export(
                    metadata: CollectionExportMetadata(name: "Export \(UUID().uuidString)", note: nil),
                    items: [.document(doc)])
                defer { try? FileManager.default.removeItem(at: url) }
                return try #require(PDFDocument(data: try Data(contentsOf: url)))
            }
            let pdf = try await export(with: FigureImageStore(library: library))
            var drawn: [(count: Int, bounds: CGRect)] = []
            for index in 0..<pdf.pageCount {
                let red = try redPixels(of: try #require(pdf.page(at: index)))
                if red.count > 0 { drawn.append(red) }
            }
            #expect(drawn.count == 1, "the image must be drawn on exactly one page: \(drawn)")
            let image = try #require(drawn.first)
            // 150 by 100 points, from the left edge of the text column (the page's 72-point margin).
            #expect(abs(image.bounds.width - 150) <= 2 && abs(image.bounds.height - 100) <= 2, "\(image.bounds)")
            #expect(abs(image.bounds.minX - 72) <= 2, "the image is not in the text column: \(image.bounds)")
            #expect(image.count > 14_000 && image.count < 16_000, "\(image.count) red pixels")
            let text = (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n")
            #expect(text.contains("Locations at Which Military Air Transit Rights Are Desired"))
            #expect(FigureFixtures.count("[Figure]", in: text) == 2, "the two absent images print their placeholders")

            // With no image on the device nothing is drawn, and all three print the placeholder.
            let without = try await export(with: FigureImageStore())
            for index in 0..<without.pageCount {
                #expect(try redPixels(of: try #require(without.page(at: index))).count == 0)
            }
            let plain = (0..<without.pageCount).compactMap { without.page(at: $0)?.string }.joined(separator: "\n")
            #expect(FigureFixtures.count("[Figure]", in: plain) == 3)
        }
    }

    @Test("Word stores the image once as word/media/figure1.png and draws it in the paragraph under its head")
    func docxEmbedsTheImage() async throws {
        try await FigureTestImages.withLibrary { library in
            let png = try FigureTestImages.png(width: 300, height: 200)
            #expect(library.store(png, volumeId: "frus1946v01", fileName: "figure_1162.png"))
            let exporter = DocxCollectionExporter()
            exporter.figureImages = FigureImageStore(library: library)
            // d587, and after it the same map again inside a paragraph.
            let model = try await ListShapeFixtures.renderModel(
                FigureFixtures.d587.replacing("</div>", with: "<p>Again: <figure><graphic url=\"figure_1162\"/></figure> as above.</p></div>"),
                converter: ASTToRenderNodeConverter(volumeId: "frus1946v01"))
            let doc = CollectionExportDocument(
                documentId: model.documentId, volumeId: "frus1946v01", sortOrder: 1,
                title: "Fixture document", bodyText: "", renderModel: model)
            let url = try await exporter.export(
                metadata: CollectionExportMetadata(name: "Export \(UUID().uuidString)", note: nil),
                items: [.document(doc)], options: CollectionExportOptions())
            defer { try? FileManager.default.removeItem(at: url) }
            let data = try Data(contentsOf: url)
            let package = String(decoding: data, as: UTF8.self)

            // The part, its bytes, its content type and its relationship.
            #expect(FigureFixtures.count("word/media/figure1.png", in: package) == 2,
                    "one local header and one central-directory entry")
            #expect(!package.contains("word/media/figure2.png"), "the same image was stored twice")
            #expect(data.range(of: png) != nil, "the image's bytes are not in the package")
            #expect(package.contains("<Default Extension=\"png\" ContentType=\"image/png\"/>"))
            #expect(package.contains("<Relationship Id=\"rIdFigure1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/image\" Target=\"media/figure1.png\"/>"))
            #expect(package.contains("xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\""))

            // Drawn twice — under its head, and inside the sentence that names it again — at
            // 150 by 100 points (12,700 EMU to the point).
            let body = try FigureExportTests.body(of: package)
            #expect(FigureFixtures.count("<a:blip r:embed=\"rIdFigure1\"/>", in: body) == 2)
            #expect(FigureFixtures.count("<wp:extent cx=\"1905000\" cy=\"1270000\"/>", in: body) == 2)
            #expect(body.contains("descr=\"Locations at Which Military Air Transit Rights Are Desired\""))
            let head = try #require(body.range(of: "Locations at Which Military Air Transit Rights Are Desired</w:t>"))
            let drawing = try #require(body.range(of: "<w:drawing>", range: head.upperBound..<body.endIndex))
            let table = try #require(body.range(of: "<w:tbl>", range: head.upperBound..<body.endIndex))
            #expect(drawing.lowerBound < table.lowerBound, "the image must come between its head and the table")
            #expect(FigureFixtures.count("</w:p>", in: String(body[head.upperBound..<drawing.lowerBound])) == 1,
                    "the image is in the paragraph after its head's")
            // The second, inside its sentence: one paragraph holding the words either side of it.
            let sentence = try #require(body.matches(of: /<w:p>(?:(?!<\/w:p>)[\s\S])*Again: [\s\S]*?<\/w:p>/).first).output
            #expect(sentence.contains("<w:drawing>") && sentence.contains(" as above."),
                    "an image alone must stay in its line: \(sentence.prefix(400))")
            // The two absent maps print the placeholder.
            #expect(FigureFixtures.count(">[Figure]<", in: body) == 2)
        }
    }

    @Test("In a Word footnote an image prints as its placeholder, and the footnotes part names no relationship")
    func docxFootnoteImageIsThePlaceholder() async throws {
        try await FigureTestImages.withLibrary { library in
            #expect(library.store(try FigureTestImages.png(width: 30, height: 20), volumeId: "v", fileName: "mark.png"))
            let exporter = DocxCollectionExporter()
            exporter.figureImages = FigureImageStore(library: library)
            let model = try await ListShapeFixtures.renderModel("""
                <div type="document" xml:id="d1">
                  <p>Body <figure><graphic url="mark"/></figure> text.<note n="1" xml:id="d1fn1">A note with a mark <figure><graphic url="mark"/></figure> and a video.<figure><head>Reel 1</head><iframe src="//players.brightcove.net/x"/></figure></note></p>
                </div>
                """, converter: ASTToRenderNodeConverter(volumeId: "v"))
            let package = try await FigureExportTests.docxPackage(model, volumeId: "v", exporter: exporter)
            let body = try FigureExportTests.body(of: package)
            #expect(FigureFixtures.count("<w:drawing>", in: body) == 1, "the body's mark is drawn")
            let start = try #require(package.range(of: "<w:footnotes "))
            let end = try #require(package.range(of: "</w:footnotes>", range: start.upperBound..<package.endIndex))
            let footnotes = String(package[start.lowerBound..<end.upperBound])
            #expect(footnotes.contains("A note with a mark"), "the note was not printed")
            #expect(footnotes.contains(">[Figure]<"), "the note's mark prints no placeholder: \(footnotes)")
            #expect(!footnotes.contains("<w:drawing>") && !footnotes.contains("r:embed") && !footnotes.contains("r:id"),
                    "word/footnotes.xml has no relationships part: \(footnotes)")
            // The video's link prints as words and its page's address.
            #expect(footnotes.contains("Watch on history.state.gov ↗ https://history.state.gov/historicaldocuments/v/d1"),
                    "\(footnotes)")
        }
    }

    @Test("Word links an embedded video to its page")
    func docxLinksAVideo() async throws {
        let model = try await ListShapeFixtures.renderModel(
            FigureFixtures.appendix1, converter: ASTToRenderNodeConverter(volumeId: "frus1917-72PubDipv06"))
        let package = try await FigureExportTests.docxPackage(model, volumeId: "frus1917-72PubDipv06")
        let body = try FigureExportTests.body(of: package)
        let link = try #require(body.firstMatch(of: /<w:hyperlink r:id="(rId[0-9]+)">(?:(?!<\/w:hyperlink>)[\s\S])*Watch on history\.state\.gov ↗/),
                                "the video's link is not a hyperlink: \(FigureExportTests.paragraphTexts(body))")
        #expect(package.contains("<Relationship Id=\"\(link.output.1)\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink\" Target=\"https://history.state.gov/historicaldocuments/frus1917-72PubDipv06/appendix-1\" TargetMode=\"External\"/>"))
        let paragraphs = FigureExportTests.paragraphTexts(body)
        let reel = try #require(paragraphs.firstIndex(of: "Reel 1"), "\(paragraphs)")
        #expect(paragraphs[reel + 1] == "Watch on history.state.gov ↗", "\(paragraphs)")
        #expect(!package.contains("brightcove"), "the player's markup is printed")
    }

    @Test("PDF prints an embedded video's head, then its link's words and its page's address")
    func pdfPrintsAVideosAddress() async throws {
        let model = try await ListShapeFixtures.renderModel(
            FigureFixtures.appendix1, converter: ASTToRenderNodeConverter(volumeId: "frus1917-72PubDipv06"))
        let lines = FigureExportTests.lines(PDFCollectionExporter().bodyAttributedString(
            for: model, highlights: [], includeFootnotes: false))
        let reel = try #require(lines.firstIndex(of: "Reel 1"), "\(lines)")
        #expect(lines[reel + 1]
                == "Watch on history.state.gov ↗ https://history.state.gov/historicaldocuments/frus1917-72PubDipv06/appendix-1",
                "\(lines)")
    }

    @Test("The HTML export embeds the image's bytes and carries the figure's styles")
    func htmlExportEmbedsTheImage() async throws {
        try await FigureTestImages.withLibrary { library in
            let png = try FigureTestImages.png(width: 300, height: 200)
            #expect(library.store(png, volumeId: "frus1946v01", fileName: "figure_1162.png"))
            let exporter = HTMLCollectionExporter()
            exporter.figureImages = FigureImageStore(library: library)
            let model = try await d587()
            let doc = CollectionExportDocument(
                documentId: model.documentId, volumeId: "frus1946v01", sortOrder: 1,
                title: "Fixture document", bodyText: "", renderModel: model)
            let url = try await exporter.export(
                metadata: CollectionExportMetadata(name: "Export \(UUID().uuidString)", note: nil),
                items: [.document(doc)], options: CollectionExportOptions())
            defer { try? FileManager.default.removeItem(at: url) }
            let html = try String(contentsOf: url, encoding: .utf8)
            #expect(html.contains("src=\"data:image/png;base64,\(png.base64EncodedString())\""), "the image is not embedded")
            #expect(FigureFixtures.count("<img class=\"figure-image\"", in: html) == 1)
            #expect(FigureFixtures.count("<span class=\"figure-missing\">[Figure]</span>", in: html) == 2)
            #expect(html.contains(".frus-figure img.figure-image"), "the export's stylesheet has no figure rules")
            #expect(!html.contains("frusexplorer://figure"), "an exported file cannot load from the app's scheme")
        }
    }

    @Test("A highlight after a figure paints exactly its words in Word and PDF: the figure is no flat text")
    func aHighlightAfterAFigureKeepsItsWords() async throws {
        let model = try await ListShapeFixtures.renderModel(FigureFixtures.d289)
        let flat = buildFlatText(from: model)
        let target = "General Marshall"
        let range = try #require(flat.range(of: target))
        let start = flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
        let highlight = ExportHighlight(startOffset: start, endOffset: start + target.utf16.count, color: .yellow)

        let package = try await FigureExportTests.docxPackage(model, volumeId: "frus1951v03p1", highlights: [highlight])
        let runs = package.matches(of: /<w:highlight w:val="yellow"\/><\/w:rPr><w:t xml:space="preserve">([^<]*)<\/w:t>/)
        #expect(runs.map { String($0.output.1) }.joined() == target, "Word's tracker counted a figure's text")

        let body = PDFCollectionExporter().bodyAttributedString(for: model, highlights: [highlight], includeFootnotes: false)
        var painted = ""
        body.enumerateAttribute(PDFCollectionExporter.highlightAttrKey,
                                in: NSRange(location: 0, length: body.length)) { value, range, _ in
            if value != nil { painted += (body.string as NSString).substring(with: range) }
        }
        #expect(painted == target, "the PDF's tracker counted a figure's text: shaded \"\(painted)\"")

        // The same for the space drawn between two inline elements.
        let d2 = try await ListShapeFixtures.renderModel(FigureFixtures.d2)
        let d2Flat = buildFlatText(from: d2)
        let word = try #require(d2Flat.range(of: "in extenso"))
        let at = d2Flat.utf16.distance(from: d2Flat.utf16.startIndex, to: word.lowerBound)
        let late = ExportHighlight(startOffset: at, endOffset: at + 10, color: .yellow)
        let d2Package = try await FigureExportTests.docxPackage(d2, volumeId: "frus1861", highlights: [late])
        let d2Runs = d2Package.matches(of: /<w:highlight w:val="yellow"\/>(?:<[^>]*>)*<\/w:rPr><w:t xml:space="preserve">([^<]*)<\/w:t>/)
        #expect(d2Runs.map { String($0.output.1) }.joined() == "in extenso", "Word's tracker counted a drawn space")
        let d2Body = PDFCollectionExporter().bodyAttributedString(for: d2, highlights: [late], includeFootnotes: false)
        var d2Painted = ""
        d2Body.enumerateAttribute(PDFCollectionExporter.highlightAttrKey,
                                  in: NSRange(location: 0, length: d2Body.length)) { value, range, _ in
            if value != nil { d2Painted += (d2Body.string as NSString).substring(with: range) }
        }
        #expect(d2Painted == "in extenso", "the PDF's tracker counted a drawn space: shaded \"\(d2Painted)\"")
        // And both print the space.
        #expect(d2Body.string.contains("Washington, February 28, 1861."), "\(FigureExportTests.lines(d2Body))")
        let d2Text = FigureExportTests.paragraphTexts(try FigureExportTests.body(of: d2Package))
        #expect(d2Text.contains { $0.contains("Washington, February 28, 1861.") }, "\(d2Text)")
        #expect(d2Text.contains { $0.contains("read by SecState Rusk") }, "\(d2Text)")
    }

    /// Makes `resolver` — built by `make` over `library`'s volumes — record each image it is asked
    /// to fetch in `asked`, fetching none, and collect its progress messages in `status`.
    private func fetchRecordingResolver(
        library: FigureImageLibrary, context: ModelContext, asked: FigureTestImages.Counter, status: StatusLog,
        make: (AppState, ModelContext, @escaping (String?) -> Void) -> CollectionContentResolver = {
            CollectionContentResolver(appState: $0, modelContext: $1, onPreparingStatus: $2)
        }
    ) -> CollectionContentResolver {
        let appState = AppState()
        appState.downloadManager = DownloadManager(
            volumesDirectory: library.volumesDirectory,
            downloadTask: { _ in throw URLError(.cancelled) },
            onStateChanged: { _ in })
        let resolver = make(appState, context) { status.messages.append($0) }
        resolver.figureImages = FigureImageStore(library: library) { volumeId, fileName in
            await asked.add("\(volumeId)/\(fileName)")
            return false
        }
        return resolver
    }

    /// The progress messages a resolve reported, in order; `nil` clears the line.
    @MainActor
    private final class StatusLog {
        var messages: [String?] = []
    }

    /// The three maps of d587, as an export asks for them.
    private static let d587Maps = ["frus1946v01/figure_1162.png", "frus1946v01/figure_1163.png",
                                   "frus1946v01/figure_1166.png"]

    @Test("A PDF, Word or HTML export fetches the figure images that are not on the device; the preview, BibTeX, RIS and the Zotero send fetch none")
    func anExportFetchesAbsentImages() async throws {
        try await FigureTestImages.withLibrary { library in
            try FigureTestImages.seedVolume("frus1946v01", in: library)
            let container = try ModelContainer.makeTestContainer()
            let context = ModelContext(container)
            let coll = Collection(name: "Figures")
            context.insert(coll)
            let entry = CollectionEntry(collectionId: coll.id, documentId: "d587", volumeId: "frus1946v01", sortOrder: 0)
            context.insert(entry)
            try context.save()

            let asked = FigureTestImages.Counter()
            let status = StatusLog()
            let resolver = fetchRecordingResolver(library: library, context: context, asked: asked, status: status)
            let preview = try await resolver.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .preview,
                                                     printsFigureImages: true)
            let askedByThePreview = await asked.values
            #expect(askedByThePreview.isEmpty, "a .preview resolve must fetch nothing: \(askedByThePreview)")
            // The preview's model still names each image by its volume, so one on the device is drawn.
            let previewed = try #require(preview.compactMap { item -> CollectionExportDocument? in
                if case .document(let document) = item { return document }
                return nil
            }.first, "the preview resolved no document")
            #expect(previewed.renderModel?.figureImages.first == Self.map)

            // BibTeX takes the same resolve as PDF, Word and HTML, and prints citations: it says
            // it prints no image, and none is fetched. RIS and the Zotero send resolve documents only.
            _ = try await resolver.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .export,
                                           printsFigureImages: ExportFormat.bibtex.printsFigureImages)
            _ = try await resolver.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .export)
            _ = try await resolver.resolveDocuments(collection: coll, entries: [entry], allNotes: [], purpose: .export)
            let askedForCitations = await asked.values
            #expect(askedForCitations.isEmpty, "a citation export fetched figure images: \(askedForCitations)")
            #expect(status.messages.isEmpty, "\(status.messages)")

            _ = try await resolver.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .export,
                                           printsFigureImages: ExportFormat.pdf.printsFigureImages)
            #expect(await asked.values == Self.d587Maps)
            // The export sheet's line says what the wait is for, and is cleared afterwards.
            #expect(status.messages == ["Fetching figure images…", nil], "\(status.messages)")
        }
    }

    @Test("Each export format says whether it prints a figure's image, and the export sheet hands the resolver its format's answer")
    func onlyTheFormatsThatPrintImagesFetchThem() throws {
        #expect(ExportFormat.allCases.filter(\.printsFigureImages) == [.pdf, .html, .docx])
        #expect(ExportFormat.allCases.filter { !$0.printsFigureImages } == [.zoteroJSON, .bibtex, .fruscollection])

        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Collections/CollectionExportSheet.swift"), encoding: .utf8)
        // The one rendered-format resolve, in `runRenderedExport`: PDF, HTML and Word take it. BibTeX, which prints
        // citations, resolves documents only since L35, as RIS and the Zotero send do.
        #expect(source.components(separatedBy: "makeResolver().resolve(").count == 2, "the sheet resolves items once")
        let call = try #require(source.range(of: "makeResolver().resolve"))
        let arguments = try #require(WindowTargetingTests.balancedBlock(in: source, from: call.upperBound, open: "(", close: ")"))
        #expect(arguments.contains("purpose: .export"), "\(arguments)")
        #expect(arguments.contains("printsFigureImages: selectedFormat.printsFigureImages"),
                "the export sheet does not tell the resolver whether its format prints images: \(arguments)")
        // RIS, BibTeX and the Zotero send resolve documents only, through one call, which fetches none.
        #expect(source.components(separatedBy: "makeResolver().resolveDocuments(").count == 2)
    }

    @Test("An export fetches no image of a document it prints without its body")
    func anIndexEntryFetchesNoImages() async throws {
        try await FigureTestImages.withLibrary { library in
            try FigureTestImages.seedVolume("frus1946v01", in: library)
            let container = try ModelContainer.makeTestContainer()
            let context = ModelContext(container)
            let coll = Collection(name: "Figures")
            context.insert(coll)
            // d587, with three maps, as an index entry — citation and date, no body — and d588,
            // which draws the first of them again, in full.
            let outline = CollectionEntry(collectionId: coll.id, documentId: "d587", volumeId: "frus1946v01", sortOrder: 0)
            outline.bodyDepthOverride = CollectionBodyDepth.index.rawValue
            let full = CollectionEntry(collectionId: coll.id, documentId: "d588", volumeId: "frus1946v01", sortOrder: 1)
            context.insert(outline)
            context.insert(full)
            try context.save()

            let asked = FigureTestImages.Counter()
            let resolver = fetchRecordingResolver(library: library, context: context, asked: asked, status: StatusLog())
            let items = try await resolver.resolve(collection: coll, entries: [outline, full], allNotes: [],
                                                   purpose: .export, printsFigureImages: true)
            #expect(items.documents.map(\.bodyDepth) == [.index, .full])
            #expect(await asked.values == ["frus1946v01/figure_1162.png"],
                    "only the document printed in full has its image fetched")
            #expect(CollectionContentResolver.printedFigureImages(in: items) == [Self.map])
        }
    }

    @Test("An image already on the device is not asked for, and an export with nothing to fetch says nothing")
    func nothingToFetchSaysNothing() async throws {
        try await FigureTestImages.withLibrary { library in
            try FigureTestImages.seedVolume("frus1946v01", in: library)
            let png = try FigureTestImages.png(width: 8, height: 8)
            for name in ["figure_1162.png", "figure_1163.png", "figure_1166.png"] {
                #expect(library.store(png, volumeId: "frus1946v01", fileName: name))
            }
            let container = try ModelContainer.makeTestContainer()
            let context = ModelContext(container)
            let coll = Collection(name: "Figures")
            context.insert(coll)
            let entry = CollectionEntry(collectionId: coll.id, documentId: "d587", volumeId: "frus1946v01", sortOrder: 0)
            context.insert(entry)
            try context.save()
            let asked = FigureTestImages.Counter()
            let status = StatusLog()
            let resolver = fetchRecordingResolver(library: library, context: context, asked: asked, status: status)
            _ = try await resolver.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .export,
                                           printsFigureImages: true)
            #expect(await asked.values.isEmpty)
            #expect(status.messages.isEmpty, "\(status.messages)")
        }
    }

    /// A smart collection's export goes through the saved search, not the entries: a resolver
    /// whose search returns d587 stands in for one, since no search service runs here.
    private final class SmartSearchStubResolver: CollectionContentResolver {
        override func smartRefs(for collection: Collection) async throws -> [SmartDocumentRef] {
            [SmartDocumentRef(documentId: "d587", volumeId: "frus1946v01", sortOrder: 0)]
        }
    }

    @Test("A smart collection's PDF, Word or HTML export fetches its documents' absent images too")
    func aSmartCollectionsExportFetchesAbsentImages() async throws {
        try await FigureTestImages.withLibrary { library in
            try FigureTestImages.seedVolume("frus1946v01", in: library)
            let container = try ModelContainer.makeTestContainer()
            let context = ModelContext(container)
            let coll = Collection(name: "Smart figures")
            coll.savedSearchId = UUID()
            context.insert(coll)
            try context.save()
            let asked = FigureTestImages.Counter()
            let resolver = fetchRecordingResolver(library: library, context: context, asked: asked, status: StatusLog()) {
                SmartSearchStubResolver(appState: $0, modelContext: $1, onPreparingStatus: $2)
            }
            _ = try await resolver.resolve(collection: coll, entries: [], allNotes: [], purpose: .preview,
                                           printsFigureImages: true)
            #expect(await asked.values.isEmpty, "a smart collection's preview fetched images")
            let items = try await resolver.resolve(collection: coll, entries: [], allNotes: [], purpose: .export,
                                                   printsFigureImages: true)
            #expect(items.documents.map(\.documentId) == ["d587"], "the smart path resolved \(items.documents.map(\.documentId))")
            #expect(await asked.values == Self.d587Maps)
        }
    }

    /// The header an export prints above a document is read by the resolver's plain-text walk
    /// (`renderNodePlainText`), not by an exporter's body walk, so a space the parser keeps in a
    /// dateline has to be printed there too. The header reads a dateline that is the document's
    /// own child — not one inside an `<opener>`, which prints with the body. Measured 2026-10-01
    /// over the 553 manifest volumes: of the datelines holding a whitespace-only run between two
    /// inline elements, 43 are a document's own child (43 documents), 13,692 sit in an opener, 742
    /// in a closer and 9 in an attachment. `frus1865p4` d493 is one of the 43.
    @Test("An exported document's dateline keeps the space between two of its inline elements")
    func theExportedDatelineKeepsItsSpace() async throws {
        #expect(CollectionContentResolver.renderNodePlainText(
            [.plainText("Washington,"), .elementSpace, .plainText("February 28, 1861")]) == "Washington, February 28, 1861")
        try await FigureTestImages.withLibrary { library in
            // d493's own head and dateline; its text is cut to a line.
            try """
                <?xml version="1.0" encoding="UTF-8"?>
                <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
                  <div type="document" subtype="historical-document" n="493" xml:id="d493">
                    <head>Methodist New Connection Conference at Lynden, Canada West</head>
                    <dateline>
                        <hi rend="smallcaps">Methodist New Connexion Conference</hi>, <lb/>
                        <hi rend="italic">Assembled at <placeName>Lynden, C. W.</placeName>,</hi>
                        <date calendar="gregorian" when="1865-06-13"><hi rend="italic">June</hi>,
                            13, 1865</date>.</dateline>
                    <p>Resolution 109.</p>
                  </div>
                </body></text></TEI>
                """.write(to: library.volumesDirectory.appendingPathComponent("frus1865p4.xml"), atomically: true, encoding: .utf8)
            let container = try ModelContainer.makeTestContainer()
            let context = ModelContext(container)
            let coll = Collection(name: "Datelines")
            context.insert(coll)
            let entry = CollectionEntry(collectionId: coll.id, documentId: "d493", volumeId: "frus1865p4", sortOrder: 0)
            context.insert(entry)
            try context.save()
            let resolver = fetchRecordingResolver(library: library, context: context,
                                                  asked: FigureTestImages.Counter(), status: StatusLog())
            let items = try await resolver.resolve(collection: coll, entries: [entry], allNotes: [], purpose: .preview)
            let document = try #require(items.documents.first, "d493 did not resolve")
            let dateline = try #require(document.dateline, "d493 resolved with no dateline")
            #expect(dateline.hasSuffix("Assembled at Lynden, C. W., June, 13, 1865."), "\(dateline)")
            #expect(!dateline.contains("C. W.,June"), "the space between the place and the date is not printed: \(dateline)")
        }
    }

    @Test("Word draws an image wider than its column or taller than its page scaled to fit, in its shape")
    func docxFitsALargeImage() async throws {
        // The widest and the tallest images history.state.gov serves (read 2026-10-01), a map
        // over both limits, and the largest size that needs no scaling: 936 by 1,152 pixels is
        // the 6.5-inch column by the 8-inch page at two pixels to the point.
        let cases: [(width: Int, height: Int, extent: String)] = [
            (19_043, 800, "cx=\"5943600\" cy=\"249691\""),      // frus1958-60v03mSupp eq_03.png
            (2_580, 4_321, "cx=\"4367788\" cy=\"7315200\""),    // frus1894app2 figure_1074.png
            (10_568, 5_536, "cx=\"5943600\" cy=\"3113528\""),   // frus1946v01 figure_1166.png
            (936, 1_152, "cx=\"5943600\" cy=\"7315200\""),
            (300, 200, "cx=\"1905000\" cy=\"1270000\""),
        ]
        for (width, height, extent) in cases {
            let run = DocxCollectionExporter.figureDrawingRunXML(index: 0, widthPx: width, heightPx: height, description: "")
            #expect(run.contains("<wp:extent \(extent)/>"), "\(width) by \(height): \(run.prefix(260))")
            #expect(run.contains("<a:ext \(extent)/>"), "the picture's own size differs from its place's")
        }

        // And through the exporter, from the PNGs' own headers: one too wide, one too tall.
        try await FigureTestImages.withLibrary { library in
            #expect(library.store(try FigureTestImages.png(width: 1_300, height: 200), volumeId: "v", fileName: "wide.png"))
            #expect(library.store(try FigureTestImages.png(width: 200, height: 1_300), volumeId: "v", fileName: "tall.png"))
            let exporter = DocxCollectionExporter()
            exporter.figureImages = FigureImageStore(library: library)
            let model = try await ListShapeFixtures.renderModel("""
                <div type="document" xml:id="d1">
                  <p>Wide:</p><figure><graphic url="wide"/></figure>
                  <p>Tall:</p><figure><graphic url="tall"/></figure>
                </div>
                """, converter: ASTToRenderNodeConverter(volumeId: "v"))
            let body = try FigureExportTests.body(of: try await FigureExportTests.docxPackage(model, volumeId: "v", exporter: exporter))
            let extents = body.matches(of: /<wp:extent cx="(\d+)" cy="(\d+)"\/>/).map { "\($0.output.1) by \($0.output.2)" }
            // 1,300 px is 650 pt, over the 468 pt column: 468 by 72. 1,300 px tall is over the
            // 576 pt page: 88.6 by 576.
            #expect(extents == ["5943600 by 914400", "1125415 by 7315200"], "\(extents)")
        }
    }
}

// MARK: - FootnoteBlockDocxTests (#1414)

/// Real footnotes that hold a block, for `FootnoteBlockDocxTests` (#1414).
///
/// Each `<note>` is copied from its volume at corpus `550a8c5c5` with its markup intact and only its indentation
/// changed; `opensWithTable` keeps three of its table's twenty rows. Each sits in a document cut down to its heading
/// (the heading's own notes removed) and the paragraph, heading or item that carries the marker, whose prose is cut
/// before and after the note. The documents keep their `@n` and `xml:id`, and drop the `frus:doc-dateTime` attributes.
///
/// Measured over the 553 manifest volumes, counting every `<note>` inside a `div[@type="document"]` (a note nested in a
/// note counted on its own, its content excluded from the outer note's): 2,076 `<p>`s sit in a `<quote>` inside a
/// `<p>` of a note, in 941 documents; notes hold 566 outermost lists (142 labelled) in 491 documents and 61 outermost
/// tables in 52 documents — 1,571 notes, in 1,409 documents, hold at least one of the three. 8,342 notes, in 7,726
/// documents, have two or more `<p>`s of their own, and 1,069 more have one `<p>` beside words or elements of the
/// note's own. 154 more quoted `<p>`s sit in a `<quote>` directly in a note (148) or in a `<cit>` there (6, in 3 notes),
/// in 65 notes with no `<p>` of their own.
enum FootnoteBlockFixtures {

    /// `frus1940v05/d16` fn 32: a note whose `<p>` quotes two paragraphs — the commonest shape #1414 names.
    static let quotedParagraphs = """
    <div type="document" subtype="historical-document" n="16" xml:id="d16">
      <head><hi rend="italic">The Under Secretary of State</hi> (<persName type="from"><hi rend="italic">Welles</hi></persName>) <hi rend="italic">to President <persName type="to">Roosevelt</persName></hi></head>
      <p><hi rend="smallcaps">Dear Mr. President</hi>: As Chairman of the Liaison Committee, and with the full concurrence of the other members, Admiral Stark and General Marshall,<note n="32"
            xml:id="d16fn1"><p>Following notations appear at end of
                letter: <quote rend="blockquote">
                    <p>“I recommend this action. G. C. Marshall.”</p>
                    <p>“I concur H. R. Stark.”</p></quote></p></note></p>
    </div>
    """

    /// `frus1930v01/d215` fn 22: a labelled list inside the note's `<p>`, the note itself in an item of a labelled list.
    static let labelledList = """
    <div type="document" subtype="historical-document" n="215" xml:id="d215">
      <head><hi rend="italic">Protocol Relating to Military Obligations in Certain Cases of Double Nationality, Signed at The Hague, April 12, 1930</hi></head>
      <list>
        <item><hi rend="italic">The Netherlands</hi></item>
        <item>Les Pays-Bas: <list>
                <label>1°</label>
                <item>Excluent de leur acceptation Particle 3;</item>
                <label>2°</label>
                <item>N’entendent assumer aucune obligation en ce qui
                    concerne les Indes néerlandaises, le Surinam et
                        Curaçao.<note n="22" xml:id="d215fn22"
                          ><p>Translation: The Netherlands: <list>
                          <label>1.</label>
                          <item>Exclude from acceptance Article 3;</item>
                          <label>2.</label>
                          <item>Do not intend to assume any obligation as
                          regards Netherlands Indies, Surinam and
                          Curaçao.</item>
                          </list></p></note>
                    <list>
                        <item><hi rend="smallcaps">v. Eysinga</hi></item>
                        <item><hi rend="smallcaps">J. Kosters</hi></item>
                    </list></item>
            </list></item>
      </list>
    </div>
    """

    /// `frus1919Parisv03/d1` fn *: a table inside the note's first `<p>`, then a second `<p>`.
    static let tableThenParagraph = """
    <div type="document" subtype="historical-document" n="1" xml:id="d1">
      <head>PART I. Composition of the Conference</head>
      <p rend="center">UNITED STATES OF AMERICA<note n="*" xml:id="d1fn1"><p>Index
                of abbreviations: <table cols="2" rows="2">
                    <row>
                        <cell>U. S. A.</cell>
                        <cell>United States Army.</cell>
                    </row>
                    <row>
                        <cell>U. S. N.</cell>
                        <cell>United States Navy.</cell>
                    </row>
                </table></p>
            <p>[Footnote in the original.]</p></note></p>
    </div>
    """

    /// `frus1946v02/d210` fn 44: two `<p>`s, the second ending in a table — so the note ends in a table, one of 21 in
    /// the manifest volumes that do.
    static let endsInTable = """
    <div type="document" subtype="historical-document" n="210" xml:id="d210">
      <head><hi rend="italic">United States Delegation Record, Council of Foreign Ministers, Second Session, Twenty-Eighth Meeting, Palais du Luxembourg, Paris, June 27, 1946, 4 p.m.</hi></head>
      <p>6. The Bulgarian Navy (<gloss target="#t_CFM461">CFM (46)</gloss> 155<note
            n="44" xml:id="d210fn44"><p>Dated June 26, this document (<gloss
                    target="#t_CFM1">C.F.M.</gloss> Files, Lot M–88, Box 2063,
                    <gloss target="#t_CFM1">CFM</gloss> Documents) set forth the 7th
                Report of the Naval Committee which read, in full, as follows:</p>
            <p>“With reference to the naval limitations to be imposed on Bulgaria,
                the Naval Committee have agreed to recommend as follows: <table
                    cols="2" rend="width: 50%" rendition="#center-block" rows="2">
                    <row>
                        <cell>Tonnage limitation</cell>
                        <cell role="num">7250</cell>
                        <cell>tons</cell>
                    </row>
                    <row>
                        <cell>Personnel limitation</cell>
                        <cell role="num">3500.</cell>
                        <cell>”</cell>
                    </row>
                </table></p></note></p>
    </div>
    """

    /// `frus1969-76v41/d86` fn 7: a note that OPENS with a table (with a `<head>`), then a `<p>` — one of 8 notes in the
    /// manifest volumes that open with a table, and 5 with a list. Three of the table's twenty rows are kept.
    static let opensWithTable = """
    <div type="document" subtype="historical-document" n="86" xml:id="d86">
      <head>86. National Intelligence Estimate</head>
      <p>the <gloss target="#t_EC_1">EC</gloss> as a unit means more to the
            other (non-member) European economies than does the US.<note n="7"
            xml:id="d86fn7">
            <table>
                <head>SELECTED COUNTRIES’ TRADE WITH THE US AND THE <gloss
                        target="#t_EC_1">EC</gloss> OF NINE* </head>
                <row>
                    <cell>Country</cell>
                    <cell>Percent of Exports to the US</cell>
                    <cell>Percent of Imports from the US</cell>
                    <cell>Percent of Exports to <gloss target="#t_EC_1"
                            >EC</gloss> of Nine</cell>
                    <cell>Percent of Imports from <gloss target="#t_EC_1"
                            >EC</gloss> of Nine</cell>
                </row>
                <row>
                    <cell>Germany</cell>
                    <cell role="num">10</cell>
                    <cell role="num">13</cell>
                    <cell role="num">47</cell>
                    <cell role="num">57</cell>
                </row>
                <row>
                    <cell>Spain</cell>
                    <cell role="num">15</cell>
                    <cell role="num">16</cell>
                    <cell role="num">47</cell>
                    <cell role="num">42</cell>
                </row>
            </table>
            <p>*All data are for calendar year 1971. [Footnote is in the
                original.]</p>
        </note></p>
    </div>
    """

    /// `frus1955-57v07/d354` fn 11: words directly in the note, then a `<p>`, an unlabelled list and another `<p>` — a
    /// note whose blocks are its own children, with no `<p>` of the note around them.
    static let runsThenBlocks = """
    <div type="document" subtype="historical-document" n="354" xml:id="d354">
      <head>354. National Intelligence Estimate</head>
      <p>Present coffee shipments are moving at a higher rate than in
            1954 and 1955, and prices have risen somewhat above 1955 levels.<note
            n="11" xml:id="d354fn11"><hi rend="underline">Average Coffee Prices
                Table:</hi> (Santos 4’s)<p>July 1954 - 88¢</p>
            <list>
                <item>February 1955 - 54¢</item>
                <item>February 1956 - 58¢</item>
                <item>December 1956 - 60¢</item>
            </list>
            <p>[Footnote in the source text.]</p></note></p>
    </div>
    """

    /// `frus1948v08/d854` fn 10: a note of two `<p>`s, written with nothing between them, and no block — one of the
    /// 8,342 notes with two or more `<p>`s of their own. The note is in the document's heading.
    static let twoParagraphs = """
    <div type="document" subtype="historical-document" n="854" xml:id="d854">
      <head><hi rend="italic">The <gloss type="from">Acting Secretary of State</gloss> to the Secretary of the Navy</hi> (<persName type="to"><hi rend="italic">Sullivan</hi></persName>)<note n="10"
            xml:id="d854fn10"><p>Marginal notation by the Chief of the Division
                of Chinese Affairs (Sprouse):</p><p>“This letter has been
                cleared by Mr. Lovett with the President and the N[ational]
                S[ecurity] C[ouncil], 12–10–48.”</p></note></head>
    </div>
    """

    /// `frus1945Berlinv02/d710a-13` fn 6: a `<quote>` of two paragraphs directly in a note that has no `<p>` of its own
    /// — one of the 65 such notes, whose 154 quoted `<p>`s #1414's own count of quoted paragraphs leaves out.
    static let quoteInTheNote = """
    <div type="document" subtype="historical-document" n="[Unnumbered document following Document 710 (#13)]"
         xml:id="d710a-13">
      <head><hi rend="italic">Rapporteur’s Report</hi></head>
      <p>especially the arrangements for the early holding of free and unfettered elections.<note n="6"
            xml:id="d710a-13fn6">Following this
                paragraph are the following manuscript notations by <persName
                    corresp="#p_THS1">Truman</persName>: <quote
                    rend="blockquote">
                    <p>“Poles should go back to Poland.”</p>
                    <p>“Agreed to for change in Soviet wording.”</p>
                </quote></note></p>
    </div>
    """
}

/// A footnote in a Word export prints every block it holds (#1414).
///
/// `DocxCollectionExporter` wrote each note as ONE `FootnoteText` paragraph of runs, and a block in a run context
/// prints nothing there — so a paragraph quoted in a note, a list or a table in one, vanished from `word/footnotes.xml`
/// while HTML and PDF printed it, and a note's own paragraphs ran together into one. Eight tests export one real note
/// (`FootnoteBlockFixtures`) through the real exporter; three export notes of their own, each saying why in its doc —
/// one note apiece, except `aNotesParagraphOpensOnItsFirstWord`, which exports four, two of them copied from real
/// volumes. Every test reads the printed footnote back out of the package, which the exporter writes stored (uncompressed), so
/// the part is searchable in the archive bytes.
///
/// `printed` trims each paragraph's text, so the tests that read paragraphs through it cannot see a space at either end
/// of one. The spacing is pinned by the two tests that compare a footnote's exact XML: `blockFreeNoteIsUnchanged` and
/// `aNotesParagraphOpensOnItsFirstWord`.
///
/// The suite runs on any destination: nothing here depends on the device.
@Suite("A footnote's quoted paragraphs, lists and tables print in Word (#1414)")
struct FootnoteBlockDocxTests {

    /// One paragraph as Word prints it.
    struct Printed: Equatable, CustomStringConvertible {
        /// The text of its runs, trimmed of the spaces either side — so a doubled or missing space at a paragraph's
        /// edge is invisible here, and only an exact-XML test can see it.
        let text: String
        /// Its paragraph style, or `nil` when it names none.
        let style: String?
        /// Whether it carries the footnote's own number: the volume's, as a custom mark's run since L34 (#2001),
        /// where it was Word's count (`<w:footnoteRef/>`).
        let carriesNumber: Bool
        /// Whether it is a paragraph of a table cell.
        let inTable: Bool
        /// Its left indent, in twentieths of a point, when it states one.
        let indent: String?

        /// The paragraph as a failure message prints it: its style and place, then its text.
        var description: String {
            "[\(style ?? "-")\(carriesNumber ? " #" : "")\(inTable ? " cell" : "")\(indent.map { " ind \($0)" } ?? "")] \(text)"
        }
    }

    /// Exports `documentXML` as one collection document, with footnotes on, and returns its `word/footnotes.xml` part.
    private func footnotesPart(_ documentXML: String) async throws -> String {
        let model = try await ListShapeFixtures.renderModel(documentXML)
        let doc = CollectionExportDocument(
            documentId: model.documentId, volumeId: "frus1940v05", sortOrder: 1,
            title: "Footnote fixture", bodyText: "", renderModel: model)
        var options = CollectionExportOptions()
        options.includeFootnotes = true
        // A name of its own: the tests run in parallel, and each writes a file named after its collection.
        let url = try await DocxCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Footnotes \(UUID().uuidString)", note: nil),
            items: [.document(doc)], options: options)
        defer { try? FileManager.default.removeItem(at: url) }
        let package = String(decoding: try Data(contentsOf: url), as: UTF8.self)
        let open = try #require(package.range(of: "<w:footnotes "), "the package has no word/footnotes.xml")
        let close = try #require(package.range(of: "</w:footnotes>", range: open.upperBound..<package.endIndex))
        return String(package[open.lowerBound..<close.upperBound])
    }

    /// The `<w:footnote w:id="…">…</w:footnote>` element of `part` that holds `needle`.
    private func footnote(containing needle: String, in part: String) throws -> String {
        let hit = try #require(part.range(of: needle), "\"\(needle)\" is not in word/footnotes.xml")
        let open = try #require(part.range(of: "<w:footnote w:id=", options: .backwards,
                                           range: part.startIndex..<hit.lowerBound))
        let close = try #require(part.range(of: "</w:footnote>", range: hit.upperBound..<part.endIndex))
        return String(part[open.lowerBound..<close.upperBound])
    }

    /// Every paragraph of `xml` in document order, a table's cell paragraphs at their place among the rest.
    private func printed(_ xml: String) -> [Printed] {
        var depth = 0
        var paragraphs: [Printed] = []
        for match in xml.matches(of: /<w:tbl>|<\/w:tbl>|<w:p\/>|<w:p>(.*?)<\/w:p>/.dotMatchesNewlines()) {
            switch match.output.0 {
            case "<w:tbl>": depth += 1
            case "</w:tbl>": depth -= 1
            default:
                let whole = match.output.1.map(String.init) ?? ""
                // The note's number, a run of its own in the reference style (L34), is no part of its text.
                let mark = /<w:r><w:rPr><w:rStyle w:val="FootnoteReference"\/><\/w:rPr><w:t xml:space="preserve">[^<]*<\/w:t><\/w:r>/
                let body = whole.replacing(mark, with: "")
                let text = body.matches(of: /<w:t(?: xml:space="preserve")?>([^<]*)<\/w:t>/)
                    .map { String($0.output.1) }.joined()
                paragraphs.append(Printed(
                    text: text.trimmingCharacters(in: .whitespaces),
                    style: body.firstMatch(of: /<w:pStyle w:val="([^"]+)"\/>/).map { String($0.output.1) },
                    carriesNumber: whole.contains(mark),
                    inTable: depth > 0,
                    indent: body.firstMatch(of: /<w:ind w:left="([0-9]+)"\/>/).map { String($0.output.1) }))
            }
        }
        return paragraphs
    }

    @Test("A paragraph quoted in a note's own paragraph prints in Word, each as a paragraph of the note")
    func quotedParagraphsPrint() async throws {
        let note = try footnote(containing: "Following notations appear",
                                in: try await footnotesPart(FootnoteBlockFixtures.quotedParagraphs))
        let paragraphs = printed(note)
        #expect(paragraphs.map(\.text) == ["Following notations appear at end of letter:",
                                           "“I recommend this action. G. C. Marshall.”",
                                           "“I concur H. R. Stark.”"],
                "\(paragraphs)")
        // The number opens the note once, on its first words.
        #expect(paragraphs.map(\.carriesNumber) == [true, false, false], "\(paragraphs)")
        #expect(paragraphs.allSatisfy { $0.style == "FootnoteText" }, "\(paragraphs)")
    }

    @Test("A labelled list in a note prints in Word, each label before its item, at the note's size")
    func labelledListPrints() async throws {
        let note = try footnote(containing: "Translation: The Netherlands:",
                                in: try await footnotesPart(FootnoteBlockFixtures.labelledList))
        let paragraphs = printed(note)
        #expect(paragraphs.map(\.text) == [
            "Translation: The Netherlands:",
            "1. Exclude from acceptance Article 3;",
            "2. Do not intend to assume any obligation as regards Netherlands Indies, Surinam and Curaçao.",
        ], "\(paragraphs)")
        #expect(paragraphs.map(\.carriesNumber) == [true, false, false], "\(paragraphs)")
        // An item is a footnote paragraph, indented as a list's item is in the body.
        #expect(paragraphs.map(\.style) == ["FootnoteText", "FootnoteText", "FootnoteText"], "\(paragraphs)")
        #expect(paragraphs.map(\.indent) == [nil, "360", "360"], "\(paragraphs)")
    }

    @Test("A table in a note prints in Word between the note's paragraphs, and the note's second paragraph is its own")
    func tableAndSecondParagraphPrint() async throws {
        let note = try footnote(containing: "Index of abbreviations:",
                                in: try await footnotesPart(FootnoteBlockFixtures.tableThenParagraph))
        let paragraphs = printed(note)
        #expect(paragraphs.map(\.text) == ["Index of abbreviations:", "U. S. A.", "United States Army.",
                                           "U. S. N.", "United States Navy.", "[Footnote in the original.]"],
                "\(paragraphs)")
        #expect(paragraphs.map(\.inTable) == [false, true, true, true, true, false], "\(paragraphs)")
        #expect(paragraphs.allSatisfy { $0.style == "FootnoteText" }, "a cell must print at the note's size: \(paragraphs)")
        #expect(note.matches(of: /<w:tbl>/).count == 1, "\(note)")
    }

    /// Word ends every story on a paragraph; a footnote whose last block is a table gets an empty one after it.
    @Test("A note that ends in a table prints the table and closes on a paragraph of its own")
    func noteEndingInATableClosesOnAParagraph() async throws {
        let note = try footnote(containing: "Report of the Naval Committee",
                                in: try await footnotesPart(FootnoteBlockFixtures.endsInTable))
        let paragraphs = printed(note)
        #expect(paragraphs.map(\.text) == [
            "Dated June 26, this document (C.F.M. Files, Lot M–88, Box 2063, CFM Documents) set forth the 7th Report of the Naval Committee which read, in full, as follows:",
            "“With reference to the naval limitations to be imposed on Bulgaria, the Naval Committee have agreed to recommend as follows:",
            "Tonnage limitation", "7250", "tons", "Personnel limitation", "3500.", "”",
            "",
        ], "\(paragraphs)")
        #expect(paragraphs.last == Printed(text: "", style: "FootnoteText", carriesNumber: false, inTable: false,
                                           indent: nil),
                "\(paragraphs)")
        let body = note.replacing(/\s*<\/w:footnote>$/, with: "")
        #expect(body.hasSuffix("</w:p>"), "the footnote must end on a paragraph: \(note)")
    }

    /// The table's `<head>` is its printed caption (#1495): until then the converter dropped it and this note printed
    /// its number straight above the first row. The caption is part of the table block, so it follows the number's line
    /// as the table did, in the note's style, and is not a cell.
    @Test("A note that opens with a captioned table prints its number on a line, then the caption, before the table")
    func noteOpeningWithATablePrintsItsNumberFirst() async throws {
        let note = try footnote(containing: "All data are for calendar year 1971.",
                                in: try await footnotesPart(FootnoteBlockFixtures.opensWithTable))
        let paragraphs = printed(note)
        try #require(paragraphs.count >= 2, "\(paragraphs)")
        #expect(paragraphs[0] == Printed(text: "", style: "FootnoteText", carriesNumber: true, inTable: false, indent: nil),
                "\(paragraphs)")
        #expect(paragraphs[1] == Printed(text: "SELECTED COUNTRIES’ TRADE WITH THE US AND THE EC OF NINE*",
                                         style: "FootnoteText", carriesNumber: false, inTable: false, indent: nil),
                "the table's caption must print as a footnote paragraph before its first row: \(paragraphs)")
        let cells = paragraphs.dropFirst(2).prefix(while: \.inTable).map(\.text)
        #expect(cells == ["Country", "Percent of Exports to the US", "Percent of Imports from the US",
                          "Percent of Exports to EC of Nine", "Percent of Imports from EC of Nine",
                          "Germany", "10", "13", "47", "57", "Spain", "15", "16", "47", "42"],
                "\(paragraphs)")
        #expect(paragraphs.last?.text == "*All data are for calendar year 1971. [Footnote is in the original.]",
                "\(paragraphs)")
        #expect(paragraphs.filter(\.carriesNumber).count == 1, "\(paragraphs)")
    }

    @Test("A note's own words, a paragraph and a list directly in the note each print in Word, in order")
    func runsThenBlocksPrintInOrder() async throws {
        let note = try footnote(containing: "Average Coffee Prices",
                                in: try await footnotesPart(FootnoteBlockFixtures.runsThenBlocks))
        let paragraphs = printed(note)
        #expect(paragraphs.map(\.text) == ["Average Coffee Prices Table: (Santos 4’s)", "July 1954 - 88¢",
                                           "• February 1955 - 54¢", "• February 1956 - 58¢",
                                           "• December 1956 - 60¢", "[Footnote in the source text.]"],
                "\(paragraphs)")
        #expect(paragraphs.map(\.carriesNumber) == [true, false, false, false, false, false], "\(paragraphs)")
        // The words before the first block keep their formatting.
        #expect(note.contains("<w:u w:val=\"single\"/></w:rPr><w:t xml:space=\"preserve\">Average Coffee Prices"),
                "\(note)")
    }

    /// Before #1414 the two paragraphs, written with nothing between them, printed as one: "(Sprouse):“This letter".
    @Test("A note's own paragraphs print as paragraphs of the note in Word, not run together")
    func notesOwnParagraphsStayApart() async throws {
        let note = try footnote(containing: "Marginal notation",
                                in: try await footnotesPart(FootnoteBlockFixtures.twoParagraphs))
        let paragraphs = printed(note)
        #expect(paragraphs.map(\.text) == [
            "Marginal notation by the Chief of the Division of Chinese Affairs (Sprouse):",
            "“This letter has been cleared by Mr. Lovett with the President and the N[ational] S[ecurity] C[ouncil], 12–10–48.”",
        ], "\(paragraphs)")
        #expect(paragraphs.map(\.carriesNumber) == [true, false], "\(paragraphs)")
    }

    /// The note has no `<p>` of its own, so the converter wraps its words and the `<quote>` in one paragraph, and the old
    /// footnote printed that paragraph's runs, in which each quoted `<p>` printed nothing: Truman's two notations
    /// vanished, and the note ended on "by Truman:".
    @Test("A quote of paragraphs directly in a note prints in Word, each as a paragraph of the note")
    func quoteDirectlyInTheNotePrints() async throws {
        let note = try footnote(containing: "Following this paragraph",
                                in: try await footnotesPart(FootnoteBlockFixtures.quoteInTheNote))
        let paragraphs = printed(note)
        #expect(paragraphs.map(\.text) == ["Following this paragraph are the following manuscript notations by Truman:",
                                           "“Poles should go back to Poland.”",
                                           "“Agreed to for change in Soviet wording.”"],
                "\(paragraphs)")
        #expect(paragraphs.map(\.carriesNumber) == [true, false, false], "\(paragraphs)")
        #expect(paragraphs.allSatisfy { $0.style == "FootnoteText" }, "\(paragraphs)")
    }

    /// No note in the manifest volumes holds a list head, a salute, a trailing label, a figure with a graphic, a
    /// heading, a dateline or an attachment, and none has a table in a table; this one holds them all, and a page break
    /// in its attachment, so every paragraph a block can make inside a footnote is checked for the footnote's style. It
    /// fails if any of them prints as a body paragraph, or if the page break breaks the page. It also holds a quoted
    /// paragraph beside its labelled list and its table, the three shapes #1414's triage asked to see in one note.
    @Test("Every paragraph a footnote prints in Word is a footnote paragraph, whatever block made it")
    func everyFootnoteParagraphIsFootnoteText() async throws {
        let part = try await footnotesPart("""
        <div type="document" xml:id="d1">
          <p>Body text.<note n="1" xml:id="d1fn1"><p>Lead words.<quote><p>A quoted paragraph.</p></quote></p><head>A heading in a note</head><dateline>A dateline in a note</dateline><list><head>Heads:</head><salute>By desire:</salute><label>a.</label><item>One.</item><label>b.</label></list><figure><graphic url="figure_0001"/></figure><frus:attachment><head>An attachment heading</head>Loose attachment words.<pb n="5" xml:id="pg_5"/><p>Attachment words.</p></frus:attachment><table><row><cell>Outer cell</cell><cell><table><row><cell>Inner cell</cell></row></table></cell></row></table></note></p>
        </div>
        """)
        let note = try footnote(containing: "Lead words.", in: part)
        let paragraphs = printed(note)
        // The attachment's rule is the paragraph with no words before its heading; the two empty paragraphs at
        // the end close the cell that ends in a table and the note that ends in one.
        #expect(paragraphs.map(\.text) == ["Lead words.", "A quoted paragraph.", "A heading in a note",
                                           "A dateline in a note", "Heads:", "By desire:", "a. One.", "b.",
                                           "[Figure]", "", "An attachment heading",
                                           "Loose attachment words.", "Attachment words.", "Outer cell", "Inner cell",
                                           "", ""],
                "\(paragraphs)")
        #expect(paragraphs.count == 17)
        #expect(paragraphs.allSatisfy { $0.style == "FootnoteText" }, "\(paragraphs)")
        // Nothing in the footnotes part is a body paragraph, and no page breaks inside a note.
        for bodyStyle in ["Normal", "Heading3", "Dateline", "AttachmentHeading"] {
            #expect(!part.contains("<w:pStyle w:val=\"\(bodyStyle)\"/>"), "a footnote printed a \(bodyStyle) paragraph")
        }
        #expect(!part.contains("<w:br w:type=\"page\"/>"), "a page break inside a note broke the page: \(note)")
        #expect(note.contains("<w:pBdr>"), "the attachment's rule did not print")
    }

    /// A control, not a guard: it passes before #1414's fix and after. A note that holds no block and one paragraph —
    /// nearly every note in the corpus — prints the exact XML it always has. It takes the same split as every other
    /// note, not a way around it: the converter wraps a note of words in one paragraph, and a paragraph is a block to
    /// `paragraphsDocx`, so this pins the split's output for the commonest note.
    @Test("A note holding no block prints in Word exactly as it always has")
    func blockFreeNoteIsUnchanged() async throws {
        let part = try await footnotesPart("""
        <div type="document" xml:id="d1">
          <p>Body text.<note n="1" xml:id="d1fn1">A plain note, with <hi rend="italic">italics</hi>.</note></p>
        </div>
        """)
        let note = try footnote(containing: "A plain note", in: part)
        // L34 (#2001): the note opens on the volume's number, where it opened on Word's count.
        #expect(note == "<w:footnote w:id=\"1\">\n"
                + "        <w:p><w:pPr><w:pStyle w:val=\"FootnoteText\"/></w:pPr>"
                + "<w:r><w:rPr><w:rStyle w:val=\"FootnoteReference\"/></w:rPr><w:t xml:space=\"preserve\">1</w:t></w:r>"
                + "<w:r><w:t xml:space=\"preserve\"> </w:t></w:r>"
                + "<w:r><w:t xml:space=\"preserve\">A plain note, with </w:t></w:r>"
                + "<w:r><w:rPr><w:i/></w:rPr><w:t xml:space=\"preserve\">italics</w:t></w:r>"
                + "<w:r><w:t xml:space=\"preserve\">.</w:t></w:r></w:p>\n"
                + "      </w:footnote>")
    }

    /// Whitespace normalisation keeps one space where a note's text opened on whitespace, and the old footnote printed
    /// it after the space that follows the number: two spaces. Eight footnotes in the manifest volumes open that way,
    /// counting through an inline element to the first words it prints (`<persName>` excepted, since the parser strips
    /// the space at its own edge). Five are notes of bare words: one opens on the space itself (`frus1977-80v27` d113
    /// fn 7), three inside a `<hi>` (`frus1872p2v3` d5 fn 24 ` Ubi supra`, `frus1925v02` d601 fn 3 ` Ibid`,
    /// `frus1951v01` d39 fn 1 ` Ante`) and one inside a `<ref>` (`frus1969-76v41` d76 fn 4 ` Document 71`). Three
    /// open in their first `<p>` (`frus1958-60v16` d335 fn 3, d341 fn 3, d358 fn 2). Each paragraph a split opens now
    /// starts on its first word (`trimmingLeadingSpace(ofFirstRun:)`), and every shape reaches it: a note of bare words
    /// is wrapped in a paragraph, and the trim cuts the first `<w:t>` of the first run whatever formatting that run
    /// carries. `printed` trims, so only the exact XML can show the space; this pins it for bare words, for an italic
    /// and a cross-reference run (notes 3 and 4 are `frus1925v02` d601 fn 3 and `frus1969-76v41` d76 fn 4), for a
    /// `<p>`, for a second paragraph that opens on a line break, and for a space inside a paragraph, which stays.
    @Test("Each paragraph of a note in Word opens on its first word, with one space after the number")
    func aNotesParagraphOpensOnItsFirstWord() async throws {
        let part = try await footnotesPart("""
        <div type="document" xml:id="d1">
          <p>Body text.<note n="1" xml:id="d1fn1"> Bare words open on a space.</note> More body text.<note n="2"
              xml:id="d1fn2"><p> Words open on a space.</p>
              <p>
                  A second paragraph, with <hi rend="italic">italics</hi>.</p></note> Still more.<note n="3"
              xml:id="d1fn3"><hi
                  rend="italic"> Ibid</hi>., pp. 3149, 3226.</note> And more.<note n="4"
              xml:id="d1fn4">
              <ref target="#d71"> Document 71</ref>.</note></p>
        </div>
        """)
        let pPr = "<w:pPr><w:pStyle w:val=\"FootnoteText\"/></w:pPr>"
        // Each note opens on the volume's number (L34, #2001), then a space.
        func number(_ label: String) -> String {
            "<w:r><w:rPr><w:rStyle w:val=\"FootnoteReference\"/></w:rPr><w:t xml:space=\"preserve\">\(label)</w:t></w:r>"
                + "<w:r><w:t xml:space=\"preserve\"> </w:t></w:r>"
        }
        let bareNote = try footnote(containing: "Bare words", in: part)
        let paragraphNote = try footnote(containing: "Words open on", in: part)
        let italicNote = try footnote(containing: "3149", in: part)
        let refNote = try footnote(containing: "Document 71", in: part)
        #expect(italicNote == "<w:footnote w:id=\"3\">\n"
                + "        <w:p>\(pPr)\(number("3"))"
                + "<w:r><w:rPr><w:i/></w:rPr><w:t xml:space=\"preserve\">Ibid</w:t></w:r>"
                + "<w:r><w:t xml:space=\"preserve\">., pp. 3149, 3226.</w:t></w:r></w:p>\n"
                + "      </w:footnote>")
        #expect(refNote == "<w:footnote w:id=\"4\">\n"
                + "        <w:p>\(pPr)\(number("4"))"
                + "<w:r><w:t xml:space=\"preserve\">Document 71</w:t></w:r>"
                + "<w:r><w:t xml:space=\"preserve\">.</w:t></w:r></w:p>\n"
                + "      </w:footnote>")
        #expect(bareNote == "<w:footnote w:id=\"1\">\n"
                + "        <w:p>\(pPr)\(number("1"))"
                + "<w:r><w:t xml:space=\"preserve\">Bare words open on a space.</w:t></w:r></w:p>\n"
                + "      </w:footnote>")
        #expect(paragraphNote == "<w:footnote w:id=\"2\">\n"
                + "        <w:p>\(pPr)\(number("2"))"
                + "<w:r><w:t xml:space=\"preserve\">Words open on a space.</w:t></w:r></w:p>\n"
                + "        <w:p>\(pPr)<w:r><w:t xml:space=\"preserve\">A second paragraph, with </w:t></w:r>"
                + "<w:r><w:rPr><w:i/></w:rPr><w:t xml:space=\"preserve\">italics</w:t></w:r>"
                + "<w:r><w:t xml:space=\"preserve\">.</w:t></w:r></w:p>\n"
                + "      </w:footnote>")
    }
}

// MARK: - CollectionExportNamingTests (#1463)

/// An unnamed collection exports as "Untitled Collection", in its file name and in its title, and no export is ever a
/// hidden file (#1463).
///
/// Every exporter named its file `sanitized(name) + extension`, and the sanitizer only replaced `/:\?%*|"<>`: a
/// collection whose name had been cleared exported as `.html`, `.docx`, `.pdf`, `.bib` — hidden dotfiles — or
/// `-zotero.ris`, and a name opening with a dot did the same. Its HTML `<title>` and `<h1>`, Word cover heading and PDF
/// cover title were blank, because the export sheet passed the stored name through while the live preview put
/// "Untitled Collection" in its place. Each test drives the real exporter, or the native file's real writer.
///
/// The suite is serialized because the exporters name their files after the collection, so two tests exporting the
/// same name in parallel would write one file. It runs on any destination.
@Suite("An unnamed collection exports as Untitled Collection, never as a hidden file (#1463)", .serialized)
struct CollectionExportNamingTests {

    /// Every rendered format, with what its exporter appends to the collection's name.
    static let formats: [(format: ExportFormat, suffix: String)] = [
        (.pdf, ".pdf"), (.html, ".html"), (.docx, ".docx"), (.bibtex, ".bib"), (.zoteroJSON, "-zotero.ris"),
    ]

    /// Exports an empty collection named `name` through `format`'s real exporter and returns the file's name.
    @MainActor
    private func exportedFileName(_ format: ExportFormat, name: String) async throws -> String {
        let exporter = try #require(format.makeExporter(), "\(format) has no exporter")
        let url = try await exporter.export(metadata: CollectionExportMetadata(name: name, note: nil), items: [])
        defer { try? FileManager.default.removeItem(at: url) }
        return url.lastPathComponent
    }

    @Test("A collection with no name exports in every format as Untitled Collection", arguments: formats.indices)
    @MainActor
    func emptyNameExportsAsUntitled(_ index: Int) async throws {
        let (format, suffix) = Self.formats[index]
        for name in ["", "   ", "\n\t"] {
            let file = try await exportedFileName(format, name: name)
            #expect(file == "Untitled Collection" + suffix, "\(format) named \(name.debugDescription) wrote \(file)")
        }
    }

    @Test("A name that opens with a dot never exports as a hidden file", arguments: formats.indices)
    @MainActor
    func leadingDotNeverHidesTheFile(_ index: Int) async throws {
        let (format, suffix) = Self.formats[index]
        for (name, expected) in [(".hidden", "hidden"), ("..", "Untitled Collection"), (" ...", "Untitled Collection"),
                                 ("./Suez", "-Suez"), (". . Suez", "Suez")] {
            let file = try await exportedFileName(format, name: name)
            #expect(file == expected + suffix, "\(format) named \(name.debugDescription) wrote \(file)")
            #expect(!file.hasPrefix("."), "\(format) named \(name.debugDescription) wrote a hidden file \(file)")
        }
    }

    /// A control, not a guard: it passes before #1463's fix and after.
    @Test("A named collection keeps its name, with the characters a file name cannot hold replaced", arguments: formats.indices)
    @MainActor
    func namedCollectionKeepsItsName(_ index: Int) async throws {
        let (format, suffix) = Self.formats[index]
        let file = try await exportedFileName(format, name: "Suez: 1956/57")
        #expect(file == "Suez- 1956-57" + suffix)
    }

    /// The shareable `.fruscollection` fell back to the lower-case stem `collection`, and kept a leading dot.
    @Test("The shareable file of an unnamed collection is Untitled Collection, and never a hidden file")
    @MainActor
    func nativeFileIsNamedLikeTheOthers() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        for (name, expected) in [("", "Untitled Collection"), ("   ", "Untitled Collection"), (".hidden", "hidden"),
                                 ("Suez: 1956/57", "Suez- 1956-57")] {
            let collection = Collection(name: name)
            context.insert(collection)
            let file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: false,
                                                           resolveNoteTexts: { _ in [] })
            let url = try NativeCollectionSerializer.writeTemporaryFile(file)
            defer { try? FileManager.default.removeItem(at: url) }
            #expect(url.lastPathComponent == expected + ".fruscollection",
                    "a collection named \(name.debugDescription) wrote \(url.lastPathComponent)")
            // The file itself still carries the name the collection has, so an import restores it as it was.
            #expect(try NativeCollectionSerializer.decode(Data(contentsOf: url)).name == name)
        }
    }

    /// Exports `collection` through the metadata the export sheet and the preview build, as HTML, Word and PDF, and
    /// returns each file's text: the page, `word/document.xml`, and the PDF's first page.
    @MainActor
    private func titlePages(_ metadata: CollectionExportMetadata) async throws -> (html: String, docx: String, pdf: String) {
        let html = try await HTMLCollectionExporter().export(metadata: metadata, items: [])
        let docx = try await DocxCollectionExporter().export(metadata: metadata, items: [])
        let pdf = try await PDFCollectionExporter().export(metadata: metadata, items: [])
        defer { for url in [html, docx, pdf] { try? FileManager.default.removeItem(at: url) } }
        let document = try #require(PDFDocument(url: pdf))
        return (try String(contentsOf: html, encoding: .utf8),
                String(decoding: try Data(contentsOf: docx), as: UTF8.self),
                try #require(document.page(at: 0)?.string))
    }

    @Test("An unnamed collection's export is titled Untitled Collection in HTML, Word and PDF")
    @MainActor
    func exportOfAnUnnamedCollectionIsTitled() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let collection = Collection(name: "")
        context.insert(collection)
        let metadata = CollectionExportMetadata.forExport(of: collection, activeProject: nil, modelContext: context)
        #expect(metadata.name == "Untitled Collection")
        let pages = try await titlePages(metadata)
        #expect(pages.html.contains("<title>Untitled Collection</title>"), "the HTML <title> is not the fallback")
        #expect(pages.html.contains("<h1>Untitled Collection</h1>"), "the HTML <h1> is not the fallback")
        #expect(pages.docx.contains("<w:pStyle w:val=\"Heading1\"/></w:pPr>\n      <w:r><w:t xml:space=\"preserve\">Untitled Collection</w:t>"),
                "the Word cover heading is not the fallback")
        #expect(pages.pdf.hasPrefix("Untitled Collection"), "the PDF cover title is not the fallback: \(pages.pdf.prefix(80))")
    }

    /// The name is resolved where the metadata is made, so metadata built by hand — as the Zotero RIS path builds it —
    /// titles and names its file the same way.
    @Test("Metadata made with a blank name reads Untitled Collection, and a name keeps its words")
    func metadataNameFallsBack() {
        #expect(CollectionExportMetadata(name: "", note: nil).name == "Untitled Collection")
        #expect(CollectionExportMetadata(name: " \n ", note: nil).name == "Untitled Collection")
        #expect(CollectionExportMetadata(name: "  Suez  ", note: nil).name == "Suez")
    }

    /// Names whose uncut file name the file system refuses. It counts 255 UTF-16 units of the name's decomposed form
    /// (`ExportFileName`, measured in review round 1), so each name here is past that: `a` (one byte, one unit), `外`
    /// (three bytes, one unit), `e` and a combining acute (a character of two code points, three bytes, two units), a
    /// flag (eight bytes, four units), and `ǖ` (U+01D6: two bytes and one unit as typed, three units and five bytes
    /// decomposed). The last is 236 bytes as typed, so a cut by those bytes kept it whole beside a 4-byte suffix and its
    /// write still failed; it is the fixture that tells a budget on the typed bytes from one the file system honours. The
    /// first round's `外` ×120 and flag ×40 were 124 and 164 units with `.pdf` — written without error before #1498's
    /// fix — so they are longer now.
    static let overlongNames = [String(repeating: "a", count: 300), String(repeating: "外", count: 260),
                                String(repeating: "e\u{301}", count: 150), String(repeating: "🇺🇸", count: 70),
                                String(repeating: "\u{01D6}", count: 118)]

    /// #1498: nothing capped the stem, so every export of such a collection failed its write in the temporary
    /// directory and the sheet reported "Could not write export file". Each format's real exporter writes the file,
    /// and the name stays within `maxLength` by both measures, so the margin left for a copy's " 2" — and the suffix
    /// the cut reserves — are pinned rather than only the file system's 255.
    @Test("A name too long for a file name is cut on a character, and every format's export is written (#1498)",
          arguments: formats.indices)
    @MainActor
    func overlongNameIsCutToFit(_ index: Int) async throws {
        let (format, suffix) = Self.formats[index]
        for name in Self.overlongNames {
            let file = try await exportedFileName(format, name: name)
            #expect(ExportFileName.length(of: file) <= ExportFileName.maxLength,
                    "\(format) wrote a name of length \(ExportFileName.length(of: file))")
            #expect(file.hasSuffix(suffix), "\(format) lost its suffix: \(file)")
            let stem = String(file.dropLast(suffix.count))
            #expect(!stem.isEmpty && name.hasPrefix(stem), "\(format) did not cut the name's own opening: \(stem)")
            // Cut on a character: every character of the stem is a whole one of the name's. Measured decomposed, because
            // a file URL hands its name back in that form (`ExportFileName`).
            let perCharacter = ExportFileName.length(of: String(try #require(name.first)))
            #expect(ExportFileName.length(of: stem) == stem.count * perCharacter,
                    "\(format) cut inside a character: \(stem.suffix(3))")
        }
    }

    @Test("The shareable file of a collection whose name is too long is written, its name cut on a character (#1498)")
    @MainActor
    func overlongNativeFileIsWritten() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        for name in Self.overlongNames {
            let collection = Collection(name: name)
            context.insert(collection)
            let file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: false,
                                                           resolveNoteTexts: { _ in [] })
            let url = try NativeCollectionSerializer.writeTemporaryFile(file)
            defer { try? FileManager.default.removeItem(at: url) }
            #expect(ExportFileName.length(of: url.lastPathComponent) <= ExportFileName.maxLength)
            #expect(url.lastPathComponent.hasSuffix(".fruscollection"))
            // The file keeps the whole name, so an import restores it as it was.
            #expect(try NativeCollectionSerializer.decode(Data(contentsOf: url)).name == name)
        }
        withExtendedLifetime(container) {}
    }

    /// D16 (2026-09-28): an unnamed collection sent to Zotero becomes a Zotero collection named "FRUS Explorer
    /// Collection - yyyy-mm-dd". The send passed the saved name through untrimmed, and none at all when it was empty, so
    /// an unnamed collection's items landed loose in the library and a name of spaces named a Zotero collection with
    /// spaces (#1497). The file exports keep "Untitled Collection" — `metadataNameFallsBack` pins that.
    @Test("A collection sent to Zotero takes its listed name, or FRUS Explorer Collection and the day when unnamed (#1497)")
    func zoteroCollectionIsNamedAsListed() throws {
        let utc = try #require(TimeZone(identifier: "UTC"))
        let day = Date(timeIntervalSince1970: 1_790_000_000)   // 2026-09-21 14:13 UTC
        for blank in ["", "   ", "\n\t"] {
            #expect(CollectionExportNaming.zoteroCollectionName(savedName: blank, on: day, timeZone: utc)
                    == "FRUS Explorer Collection - 2026-09-21", "a name of \(blank.debugDescription)")
        }
        #expect(CollectionExportNaming.zoteroCollectionName(savedName: "  Suez, 1956 \n", on: day, timeZone: utc)
                == "Suez, 1956")
        // The day is the reader's own: 01:00 on the 22nd in UTC is still the 21st in Los Angeles.
        let early = Date(timeIntervalSince1970: 1_790_038_800)   // 2026-09-22 01:00 UTC
        let losAngeles = try #require(TimeZone(identifier: "America/Los_Angeles"))
        #expect(CollectionExportNaming.zoteroCollectionName(savedName: "", on: early, timeZone: utc)
                == "FRUS Explorer Collection - 2026-09-22")
        #expect(CollectionExportNaming.zoteroCollectionName(savedName: "", on: early, timeZone: losAngeles)
                == "FRUS Explorer Collection - 2026-09-21")
    }

    /// The rule is only worth its test if the send reads it: the export sheet's one Zotero send must name its
    /// collection through it, and pass no other name.
    @Test("The export sheet's Zotero send names its collection through zoteroCollectionName (#1497)")
    func zoteroSendReadsTheRule() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Collections/CollectionExportSheet.swift")
        let text = try String(contentsOf: url, encoding: .utf8)
        let sends = text.ranges(of: "ZoteroAPIClient().send(")
        #expect(sends.count == 1, "the sheet has \(sends.count) Zotero sends, not one")
        let send = try #require(sends.first)
        let arguments = try #require(WindowTargetingTests.balancedBlock(
            in: text, from: text.index(before: send.upperBound), open: "(", close: ")"))
        #expect(arguments.contains(
            "collectionName: CollectionExportNaming.zoteroCollectionName(savedName: collection.name)"),
                "the send names its Zotero collection some other way:\n\(arguments)")
    }
}

// MARK: - UntitledSectionHeadingTests (#1465)

/// A Section heading saved with no text (#1465): the live preview shows it as "Untitled section", so its author sees a
/// section they made and have not named; every export leaves it out, whether or not documents sit under it, and a
/// named heading under it moves up one level (the owner's decision D4, 2026-09-28).
///
/// Both editors create every heading with empty text, and the resolver emitted each heading as it came — so the HTML
/// export and the preview printed `<h2 class="section-heading"></h2>` and a Contents row of `1.` and nothing, Word an
/// empty SectionHeading paragraph and an empty line in its cached contents, and PDF an empty bold heading with its rule.
/// Each test resolves through the real `CollectionContentResolver` — with `.export`, as the export sheet does, or
/// `.preview`, as the preview does — and renders through the real renderer or exporter. Runs on any destination.
@Suite("An untitled Section heading reads Untitled section in the preview and is left out of every export (#1465)",
       .serialized)
@MainActor
struct UntitledSectionHeadingTests {

    /// One row of a fixture collection, in order.
    enum Row {
        /// A Section heading with this text, at this level, setting this body-depth default.
        case heading(String, level: Int = 1, bodyDepth: String? = nil)
        /// A document entry in the fixture volume.
        case document(String)
    }

    /// Resolves a collection of `rows` for `purpose` — the volume is not on the device, so documents resolve as
    /// citations, which is all these tests read of them.
    private func resolve(_ rows: [Row],
                         purpose: CollectionContentResolver.ResolvePurpose) async throws -> [CollectionExportItem] {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let collection = Collection(name: "Sections")
        collection.defaultBodyDepth = "full"
        context.insert(collection)
        var entries: [CollectionEntry] = []
        for (index, row) in rows.enumerated() {
            switch row {
            case .heading(let text, let level, let bodyDepth):
                let entry = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "",
                                            sortOrder: index)
                entry.entryKind = .heading
                entry.text = text
                entry.level = level
                entry.bodyDepthOverride = bodyDepth
                entries.append(entry)
            case .document(let id):
                entries.append(CollectionEntry(collectionId: collection.id, documentId: id,
                                               volumeId: "sectionsvol", sortOrder: index))
            }
        }
        for entry in entries { context.insert(entry) }
        try context.save()
        let resolver = CollectionContentResolver(appState: AppState(), modelContext: context)
        let items = try await resolver.resolve(collection: collection, entries: entries, allNotes: [],
                                               purpose: purpose)
        withExtendedLifetime(container) {}
        return items
    }

    /// The headings among `items`, as text and level.
    private func headings(_ items: [CollectionExportItem]) -> [String] {
        items.compactMap {
            if case .heading(let text, let level) = $0 { return "\(level) \(text)" }
            return nil
        }
    }

    /// The document ids among `items`, in order.
    private func documents(_ items: [CollectionExportItem]) -> [String] {
        items.documents.map(\.documentId)
    }

    @Test("An export leaves out an untitled heading, with documents under it or none, and keeps its Section defaults")
    func exportDropsUntitledHeadings() async throws {
        let items = try await resolve([
            .heading("", bodyDepth: "index"), .document("d1"),
            .heading("Named"), .document("d2"),
            .heading("   \n"),
            .heading("Last"), .document("d3"),
        ], purpose: .export)
        #expect(headings(items) == ["1 Named", "1 Last"], "an untitled heading reached the export: \(headings(items))")
        #expect(documents(items) == ["d1", "d2", "d3"], "a document under an untitled heading was dropped with it")
        // The heading leaves the OUTPUT, not the outline: the document under it keeps the Section default it set.
        let bodyDepths = items.documents.map(\.bodyDepth)
        #expect(bodyDepths == [.index, .full, .full],
                "the document under the untitled heading lost its Section default: \(bodyDepths)")
    }

    @Test("A named heading under an untitled one moves up one level in an export, and its own sub-headings with it")
    func namedSubHeadingMovesUpOneLevel() async throws {
        let items = try await resolve([
            .heading(""), .heading("Sub", level: 2), .document("d1"), .heading("Deep", level: 3),
            .heading("Next", level: 1), .heading("", level: 2), .heading("Lifted", level: 3), .document("d2"),
        ], purpose: .export)
        #expect(headings(items) == ["1 Sub", "2 Deep", "1 Next", "2 Lifted"], "\(headings(items))")
    }

    @Test("An untitled heading under another moves its named heading up one level for each")
    func twoUntitledAncestorsLiftTwoLevels() async throws {
        let items = try await resolve([
            .heading(""), .heading("", level: 2), .heading("Third", level: 3), .document("d1"),
        ], purpose: .export)
        #expect(headings(items) == ["1 Third"], "\(headings(items))")
    }

    @Test("The HTML export prints no empty heading and no empty Contents row, and no placeholder either")
    func htmlExportHasNoEmptyHeading() async throws {
        let items = try await resolve([.heading(""), .document("d1"), .heading("Named"), .document("d2")],
                                      purpose: .export)
        let url = try await HTMLCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Sections \(UUID().uuidString)", note: nil), items: items)
        defer { try? FileManager.default.removeItem(at: url) }
        let page = try String(contentsOf: url, encoding: .utf8)
        #expect(!page.contains("<h2 class=\"section-heading\"></h2>"), "the export prints an empty heading")
        #expect(!page.contains("<li class=\"toc-section\"></li>"), "the export's Contents has an empty row")
        #expect(!page.contains("Untitled section"), "the preview's placeholder reached the export")
        #expect(page.contains("<h2 class=\"section-heading\">Named</h2>"), "the named heading is missing")
    }

    @Test("Word's contents hold no empty row for an untitled heading")
    func wordContentsHaveNoEmptyLine() async throws {
        let items = try await resolve([.heading(""), .document("d1"), .heading("Named"), .document("d2")],
                                      purpose: .export)
        // Since L34 Word's contents are the plan's rows, as the other two formats' are.
        let rows = CollectionContentsRow.rows(for: items, style: .citation)
        #expect(rows.count == 3, "\(rows.map(\.text))")
        #expect(!rows.contains { $0.text.isEmpty }, "the Word contents carry an empty row: \(rows.map(\.text))")
        #expect(rows.contains { $0.text == "Named" })
    }

    @Test("The preview shows an untitled heading as Untitled section, in the body and the Contents, at its own level")
    func previewShowsThePlaceholder() async throws {
        let items = try await resolve([.heading(""), .heading("Sub", level: 2), .document("d1")], purpose: .preview)
        // The preview keeps the heading, so the one under it is NOT lifted there.
        #expect(headings(items).last == "2 Sub", "\(headings(items))")
        var renderer = CollectionItemHTMLRenderer(options: CollectionExportOptions())
        renderer.showsSummaryPlaceholders = true
        let page = renderer.pageHTML(metadata: CollectionExportMetadata(name: "Sections", note: nil), items: items)
        #expect(!page.contains("<h2 class=\"section-heading\"></h2>"), "the preview prints an empty heading")
        #expect(!page.contains("<li class=\"toc-section\"></li>"), "the preview's Contents has an empty row")
        #expect(page.contains(">Untitled section</h2>"), "the preview's body does not name the untitled heading")
        #expect(page.contains(">Untitled section</li>"), "the preview's Contents does not name the untitled heading")
        #expect(page.contains("<h3 class=\"section-heading\">Sub</h3>"), "the sub-heading moved in the preview")
    }
}

// MARK: - NestedFootnoteDocxTests (#1496)

/// Three real documents whose notes hold a note of their own (#1496), each copied from its volume with the document's
/// body trimmed to its first paragraph — the notes are the volume's, word for word.
enum NestedFootnoteFixtures {

    /// `frus1951v01/d2`: the source note carries footnote 1, the gloss of "PSF" — the commonest shape, a numbered note
    /// inside a document's source note (343 of the 349 nested notes the triage measured).
    static let inSourceNote = """
    <div type="document" subtype="historical-document" n="2" xml:id="d2">
      <note rend="inline" type="source">Truman Library, Truman Papers, <gloss
              target="#t_PSF1">PSF</gloss>-Subject File<note n="1" xml:id="d2fn1"
              >President’s Secretary’s File.</note>
      </note>
      <head><hi rend="italic">Memorandum by the Director of Central Intelligence</hi>
          (<persName type="from"><hi rend="italic">Smith</hi></persName>) <hi
          rend="italic">to the <gloss type="to">National Security Council</gloss></hi></head>
      <p rend="flushleft">Subject: Probable Soviet Reaction to Full-Scale U.S. Mobilization</p>
    </div>
    """

    /// `frus1863p2/d293`: an unnumbered source note, `[Circular.]`, carrying the starred note "Same to other legations
    /// in Europe."
    static let starredInSourceNote = """
    <div type="document" subtype="historical-document" n="293" xml:id="d293">
      <note rend="inline" type="source">[Circular.]<note n="*" xml:id="d293fn1"
              >Same to other legations in Europe.</note></note>
      <head><persName type="from">Mr. Seward</persName> to <persName type="to">Mr. Koerner</persName></head>
      <p><hi rend="smallcaps">Sir:</hi> The military situation in the southwest remains unchanged. The sieges of
          Vicksburg and Port Hudson are continued.</p>
    </div>
    """

    /// `frus1950v01/d1`: the outer note is an ordinary footnote — untyped and unnumbered — and the note inside it is
    /// the document's source note, numbered 2; one of the 6 nested notes whose outer note is not a source note.
    static let inFootnote = """
    <div type="document" subtype="historical-document" n="1" xml:id="d1">
      <note>Department of State Atomic Energy Files<note n="2" type="source"
              xml:id="d1fn1">Lot 57D688, a consolidated lot file in the Department of
              State containing documentation on atomic energy policy,
              1944–1962.</note>
      </note>
      <head><hi rend="italic">Memorandum by Mr. <persName type="from">R. Gordon Arneson</persName></hi><note n="3"
          xml:id="d1fn2">Special Assistant to the Under Secretary of
          State, James E. Webb, for atomic energy policy.</note>
          <hi rend="italic">to the <gloss type="to">Secretary of State</gloss></hi></head>
      <p rend="flushleft">Subject: Policy Planning Staff Draft Paper on the International Control of Atomic Energy.</p>
    </div>
    """
}

/// A note inside another note prints in Word as text after its outer note, never as a footnote reference inside
/// `word/footnotes.xml` (#1496).
///
/// The converter collects a nested note's body like any other and leaves its marker in the outer note's children, so
/// the Word exporter gave the inner note a footnote id of its own and printed its marker, inside the OUTER note, as a
/// `<w:footnoteReference>` — a footnote referenced only from another footnote, which Word's footnote model has no
/// place for. Each test exports a real document (`NestedFootnoteFixtures`) through the real exporter with footnotes
/// on and reads `word/footnotes.xml` and `word/document.xml` back out of the package, which is written stored. Runs on
/// any destination.
@Suite("A note inside a note prints in Word after its outer note, never as a footnote in a footnote (#1496)")
struct NestedFootnoteDocxTests {

    /// The package's `word/footnotes.xml` and `word/document.xml` for `documentXML`, exported with footnotes on.
    private func parts(_ documentXML: String) async throws -> (footnotes: String, document: String) {
        let model = try await ListShapeFixtures.renderModel(documentXML)
        let doc = CollectionExportDocument(
            documentId: model.documentId, volumeId: "frus1951v01", sortOrder: 1,
            title: "Nested note fixture", bodyText: "", renderModel: model)
        var options = CollectionExportOptions()
        options.includeFootnotes = true
        let url = try await DocxCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Nested \(UUID().uuidString)", note: nil),
            items: [.document(doc)], options: options)
        defer { try? FileManager.default.removeItem(at: url) }
        let package = String(decoding: try Data(contentsOf: url), as: UTF8.self)
        func part(_ open: String, _ close: String) throws -> String {
            let start = try #require(package.range(of: open), "the package has no \(open)")
            let end = try #require(package.range(of: close, range: start.upperBound..<package.endIndex))
            return String(package[start.lowerBound..<end.upperBound])
        }
        return (try part("<w:footnotes ", "</w:footnotes>"), try part("<w:document ", "</w:document>"))
    }

    /// The ids of the `<w:footnote>` entries a part defines, separators left out.
    private func definedIds(_ footnotes: String) -> [String] {
        footnotes.matches(of: /<w:footnote w:id="([0-9]+)">/).map { String($0.output.1) }
            .filter { $0 != "0" }
    }

    /// The ids `xml` references with `<w:footnoteReference>`.
    private func referencedIds(_ xml: String) -> [String] {
        xml.matches(of: /<w:footnoteReference(?: w:customMarkFollows="1")? w:id="(-?[0-9]+)"\/>/).map { String($0.output.1) }
    }

    /// The `<w:footnote>` element of `footnotes` that holds `needle`.
    private func footnote(containing needle: String, in footnotes: String) throws -> String {
        let hit = try #require(footnotes.range(of: needle), "\"\(needle)\" is not in word/footnotes.xml")
        let open = try #require(footnotes.range(of: "<w:footnote w:id=", options: .backwards,
                                                range: footnotes.startIndex..<hit.lowerBound))
        let close = try #require(footnotes.range(of: "</w:footnote>", range: hit.upperBound..<footnotes.endIndex))
        return String(footnotes[open.lowerBound..<close.upperBound])
    }

    /// Each fixture, with a phrase of its outer note, a phrase of its inner note, and the inner note's label.
    static let cases: [(xml: String, outer: String, inner: String, label: String)] = [
        (NestedFootnoteFixtures.inSourceNote, "PSF", "President’s Secretary’s File.", "1"),
        (NestedFootnoteFixtures.starredInSourceNote, "[Circular.]", "Same to other legations in Europe.", "*"),
        (NestedFootnoteFixtures.inFootnote, "Atomic Energy Files", "Lot 57D688", "2"),
    ]

    @Test("A note inside a note prints after its outer note, in the same Word footnote, with no reference in footnotes.xml",
          arguments: cases.indices)
    func nestedNotePrintsAfterItsOuterNote(_ index: Int) async throws {
        let fixture = Self.cases[index]
        let (footnotes, document) = try await parts(fixture.xml)
        #expect(referencedIds(footnotes).isEmpty,
                "word/footnotes.xml references a footnote from inside a footnote: \(referencedIds(footnotes))")
        let outer = try footnote(containing: fixture.outer, in: footnotes)
        let outerEnd = try #require(outer.range(of: fixture.outer))
        let inner = try #require(outer.range(of: fixture.inner),
                                 "the inner note is not in its outer note's Word footnote: \(outer)")
        #expect(outerEnd.upperBound <= inner.lowerBound, "the inner note prints before its outer note: \(outer)")
        // Its label still marks it, in both places: superscript where the outer note cites it, and before its text.
        let superscriptLabel = "<w:vertAlign w:val=\"superscript\"/></w:rPr><w:t>\(fixture.label)</w:t>"
        #expect(outer.components(separatedBy: superscriptLabel).count - 1 == 2,
                "the label \(fixture.label) is not printed, superscript, at the marker and before the note: \(outer)")
        // Every footnote Word holds is one the body cites, and every one the body cites exists.
        #expect(Set(definedIds(footnotes)) == Set(referencedIds(document)),
                "footnotes.xml defines \(definedIds(footnotes)), document.xml references \(referencedIds(document))")
        #expect(definedIds(footnotes).count == referencedIds(document).count)
    }
}

// MARK: - CollectionListNameTests (#1464)

/// Every row that lists a collection by name reads it through `CollectionEditorNaming.listName` (#1464), so a
/// collection with no name reads "Untitled Collection" everywhere, and one whose name is only spaces, or padded with
/// them, reads the same on every surface — and every list of them that sorts by name sorts by what its rows print.
///
/// Project Home and its Manage sheet printed the fallback under keys of their own — "Untitled Collection" by this
/// lane's base, where lane WB had already capitalized the lower-case spelling both used before — and tested the name
/// untrimmed; six more rows (the Collections list, the Mac window's picker label, three Research rows and the document
/// change review) used the shared key but tested the name untrimmed too; the Add to Collection picker's search and the
/// Research rail's collection sort read the raw name. Review round 1 found the word cloud's Collection scope and Compare
/// menus printing a fallback of their own ("Untitled", untrimmed), the unpresented `GlobalContextView` (since deleted)
/// printing the raw name, the Archives Visit picker's "from the collection" line quoting it raw, and five lists that print `listName`
/// still sorting by the raw name. So the lower-case half of `theFallbackIsSpelledOnlyWhereACollectionIsNamed` is a
/// control at this lane's base, not a guard; its sites half is what fails there. No test target hosts these views (the
/// picker's own row test says why), so the rows are read from the source, call by call; what `listName` prints is
/// pinned by `CollectionEditorNamingTests.listNameFallsBackToUntitled`, and the order by `listOrderSortsByTheListedName`.
/// Runs on any destination.
@Suite("Every row that lists a collection names it through listName (#1464)")
struct CollectionListNameTests {

    /// The app's source file at `path`, relative to `FRUSExplorer/`.
    private func source(_ path: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer").appendingPathComponent(path)
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// The balanced block that opens at the first `open` after `anchor` in `path`.
    private func block(in path: String, after anchor: String,
                       open: Character = "{", close: Character = "}") throws -> String {
        let text = try source(path)
        let hit = try #require(text.range(of: anchor), "\(path) no longer holds \(anchor.debugDescription)")
        let found = try #require(WindowTargetingTests.balancedBlock(in: text, from: hit.lowerBound,
                                                                    open: open, close: close),
                                 "no balanced block after \(anchor.debugDescription) in \(path)")
        return String(found)
    }

    /// Each row that prints a collection's name: the file, an anchor that opens the row's own block, and the name
    /// expression the row passes to `listName`.
    static let rows: [(path: String, anchor: String, savedName: String)] = [
        ("ProjectContext/ProjectHomeView.swift", "ForEach(members) { collection in", "collection.name"),
        ("ProjectContext/ProjectHomeView.swift", "private func collectionInfo(_ collection: Collection)",
         "collection.name"),
        ("Collections/CollectionListView.swift", "private struct CollectionRow: View {", "collection.name"),
        ("Collections/MacCollectionManagerView.swift", "private func collectionDisplayName(_ c: Collection)",
         "c.name"),
        ("Research/ResearchView.swift", "ForEach(sortedCollectionsWithCounts, id: \\.collection.id)",
         "item.collection.name"),
        ("Research/ResearchView.swift", "ForEach(collectionRows, id: \\.id) { row in", "row.name"),
        // The sidebar's own `case .collection(let id): key = …` comes first in the file; this is the list title's arm.
        ("Research/ResearchView.swift", "case .collection(let id):\n", "name"),
        ("DocumentView/DocumentChangeReviewSheet.swift", "Text(entry.text ?? \"\")",
         "entry.collection?.name ?? \"\""),
        // Review round 1: the word cloud's two menus. (It also listed the unpresented `GlobalContextView`'s row,
        // until lane HYG deleted that view on 2026-10-01.)
        ("Analytics/WordCloud/WordCloudView.swift", "Menu(String(localized: \"wordcloud.compare.collections\"",
         "collection.name"),
        ("Analytics/WordCloud/WordCloudView.swift", "Menu(String(localized: \"wordcloud.scope.collection\"",
         "collection.name"),
    ]

    @Test("Each row that prints a collection's name prints it through listName", arguments: rows.indices)
    func rowPrintsThroughListName(_ index: Int) throws {
        let row = Self.rows[index]
        // `case .collection(let id):` is a switch arm, not a brace: read to the next arm.
        let code: String
        if row.anchor.hasPrefix("case ") {
            let text = try source(row.path)
            let hit = try #require(text.range(of: row.anchor), "\(row.path) no longer holds \(row.anchor)")
            let next = text.range(of: "case .", range: hit.upperBound..<text.endIndex)?.lowerBound ?? text.endIndex
            code = String(text[hit.lowerBound..<next])
        } else if row.anchor.hasPrefix("Text(") {
            // The review sheet's row is the VStack that opens on the excerpt's own text.
            let text = try source(row.path)
            let hit = try #require(text.range(of: row.anchor), "\(row.path) no longer holds \(row.anchor)")
            let start = try #require(text.range(of: "Text(", range: hit.upperBound..<text.endIndex))
            code = String(try #require(WindowTargetingTests.balancedBlock(in: text, from: start.lowerBound,
                                                                         open: "(", close: ")")))
        } else {
            code = try block(in: row.path, after: row.anchor)
        }
        #expect(code.contains("CollectionEditorNaming.listName(savedName: \(row.savedName))"),
                "\(row.path) (\(row.anchor)) does not print its collection's name through listName:\n\(code)")
        #expect(!code.contains("Untitled Collection") && !code.contains("Untitled collection"),
                "\(row.path) (\(row.anchor)) still spells its own fallback:\n\(code)")
        #expect(!code.contains("defaultValue: \"Untitled\""), "\(row.path) (\(row.anchor)) still spells its own fallback:\n\(code)")
    }

    /// The Archives Visit picker's line under the plan list quoted the raw name, so an unnamed collection read 'from the
    /// collection “”' (review round 1). Every call that formats it — the iOS editor's two menus and the Mac window's —
    /// formats the name a row prints, and names the plan after the trimmed name, so an unnamed collection makes an
    /// untitled plan rather than one named with spaces.
    @Test("The Archives Visit picker names the collection as its rows do")
    func archiveVisitBasisNamesTheListedName() throws {
        var calls = 0
        for path in ["Collections/CollectionEditorView.swift", "Collections/MacCollectionManagerView.swift"] {
            let text = try source(path)
            for hit in text.ranges(of: "localized: \"archiveVisit.basis.collection %@\"") {
                calls += 1
                let format = try #require(text[..<hit.lowerBound].range(of: "String(format:", options: .backwards))
                let call = try #require(WindowTargetingTests.balancedBlock(in: text, from: format.lowerBound,
                                                                           open: "(", close: ")"))
                #expect(call.contains("CollectionEditorNaming.listName(savedName: collection.name)"),
                        "\(path) quotes the collection's raw name:\n\(call)")
                let rest = text[call.endIndex...].prefix(200)
                #expect(rest.contains("suggestedName: collection.name.trimmingCharacters(in: .whitespacesAndNewlines)"),
                        "\(path) names the plan after the untrimmed name:\n\(rest)")
            }
        }
        #expect(calls == 3, "found \(calls) Archives Visit calls, not the iOS editor's two and the Mac window's one")
    }

    /// The lists that print `listName` sorted on the raw name, so an unnamed collection sorted first while it read
    /// "Untitled Collection" and a padded name sorted by its space (review round 1).
    @Test("listOrder and sortedByListName order collections by the name each row prints")
    @MainActor
    func listOrderSortsByTheListedName() throws {
        #expect(CollectionEditorNaming.listOrder("", "Alpha") == .orderedDescending)
        #expect(CollectionEditorNaming.listOrder(" Zebra", "Beta") == .orderedDescending)
        #expect(CollectionEditorNaming.listOrder("alpha", "Beta") == .orderedAscending)
        #expect(CollectionEditorNaming.listOrder(" \n", "Untitled collection") == .orderedSame)
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let collections = [" Zebra", "", "alpha", "Beta"].map { name -> Collection in
            let collection = Collection(name: name)
            context.insert(collection)
            return collection
        }
        let sorted = CollectionEditorNaming.sortedByListName(collections)
            .map { CollectionEditorNaming.listName(savedName: $0.name) }
        #expect(sorted == ["alpha", "Beta", "Untitled Collection", "Zebra"], "\(sorted)")
        // Two that print the same keep one order, by id, whichever way they arrive.
        let twins = [Collection(name: ""), Collection(name: "  ")]
        #expect(CollectionEditorNaming.sortedByListName(twins).map(\.id)
                == CollectionEditorNaming.sortedByListName(twins.reversed()).map(\.id))
        withExtendedLifetime(container) {}
    }

    /// Each list that prints `listName` and sorts by name: the file, an anchor, the text that ends the code read, and
    /// the call its sort must make.
    static let sortedLists: [(path: String, anchor: String, end: String, call: String)] = [
        ("Research/ResearchView.swift", "private var sortedCollectionsWithCounts", "\n    }\n",
         "CollectionEditorNaming.listOrder($0.collection.name, $1.collection.name)"),
        ("Research/ResearchView.swift", "let collectionRows: [(id: UUID, name: String)]", "let hasFooter",
         "CollectionEditorNaming.listOrder($0.name, $1.name)"),
        ("DocumentView/DocumentChangeReviewSheet.swift", "private var excerpts: [CollectionEntry] {", "\n    }\n",
         "CollectionEditorNaming.listOrder($0.collection?.name ?? \"\""),
        ("ProjectContext/ProjectHomeView.swift", "struct ProjectCollectionsEditor: View {", "ForEach(members)",
         "CollectionEditorNaming.sortedByListName(allCollections)"),
        ("Analytics/WordCloud/WordCloudView.swift", "Menu(String(localized: \"wordcloud.compare.collections\"",
         "\n            }\n", "ForEach(CollectionEditorNaming.sortedByListName(collections))"),
        ("Analytics/WordCloud/WordCloudView.swift", "Menu(String(localized: \"wordcloud.scope.collection\"",
         "\n                }\n", "ForEach(CollectionEditorNaming.sortedByListName(collections))"),
    ]

    @Test("Each list that prints listName sorts by it", arguments: sortedLists.indices)
    func listSortsByTheListedName(_ index: Int) throws {
        let list = Self.sortedLists[index]
        let text = try source(list.path)
        let hit = try #require(text.range(of: list.anchor), "\(list.path) no longer holds \(list.anchor)")
        let end = text.range(of: list.end, range: hit.upperBound..<text.endIndex)?.upperBound ?? text.endIndex
        let code = String(text[hit.lowerBound..<end])
        #expect(code.contains(list.call), "\(list.path) (\(list.anchor)) does not sort by listName:\n\(code)")
        #expect(!code.contains(".name.localizedCaseInsensitiveCompare("), "\(list.path) still sorts by the raw name")
    }

    /// The spelling has one owner: a `defaultValue` of "Untitled Collection" survives only where a collection is
    /// NAMED rather than listed — the title rule itself (FRUSCoreKit's `CollectionEditorNaming.swift` since FRUS
    /// Explorer Light's S18a) and Duplicate's base name (`Models/Collection.swift`), the name a kept new collection is
    /// saved under (`CollectionEditorView.swift`), and the Mac name field's placeholder
    /// (`MacCollectionManagerView.swift`) — and the lower-case spelling nowhere.
    @Test("Untitled Collection is spelled only where a collection is named, and never in lower case")
    func theFallbackIsSpelledOnlyWhereACollectionIsNamed() throws {
        let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        var sites: [String] = []
        var lowerCase: [String] = []
        var read = 0
        // `FRUSExplorer/` and `FRUSCoreKit/`; a site under the first is named from inside it, one under the second
        // from the repository's root.
        for url in AppSourceTree.swiftFiles(in: repoRoot) {
            read += 1
            let inApp = url.path.components(separatedBy: "/FRUSExplorer/")
            let relative = inApp.count > 1
                ? inApp.last ?? url.path
                : "FRUSCoreKit/" + (url.path.components(separatedBy: "/FRUSCoreKit/").last ?? url.path)
            for (number, line) in try String(contentsOf: url, encoding: .utf8)
                .components(separatedBy: "\n").enumerated() {
                if line.contains("defaultValue: \"Untitled Collection\"") { sites.append(relative) }
                if line.contains("\"Untitled collection\"") { lowerCase.append("\(relative):\(number + 1)") }
            }
        }
        #expect(read > 400, "read \(read) Swift files: the scan is broken, not the tree clean")
        #expect(sites.sorted() == ["Collections/CollectionEditorView.swift",
                                   "Collections/MacCollectionManagerView.swift",
                                   "FRUSCoreKit/Collections/CollectionEditorNaming.swift",
                                   "Models/Collection.swift"],
                "a row spells its own Untitled Collection fallback instead of calling listName: \(sites.sorted())")
        #expect(lowerCase.isEmpty, "the lower-case spelling is back: \(lowerCase)")
    }

    /// The rail's Collections section sorted on the raw name, so a padded name sorted before "Alpha" by its space and
    /// an unnamed collection sorted first while reading "Untitled Collection".
    @Test("The Research rail sorts its collections by the name each row prints")
    @MainActor
    func railSortsByTheListedName() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        var memberships: [CollectionEntry] = []
        for name in [" Zebra", "", "Alpha"] {
            let collection = Collection(name: name)
            context.insert(collection)
            let entry = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: "vol1", sortOrder: 0)
            context.insert(entry)
            entry.collection = collection
            memberships.append(entry)
        }
        try context.save()
        let sorted = ResearchRailView.distinctCollections(from: memberships)
            .map { CollectionEditorNaming.listName(savedName: $0.name) }
        #expect(sorted == ["Alpha", "Untitled Collection", "Zebra"], "\(sorted)")
        withExtendedLifetime(container) {}
    }

    /// An imported file's name is taken as the editors take one: trimmed.
    @Test("An imported collection's name is trimmed, as an editor saves one")
    @MainActor
    func importTrimsTheName() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let source = Collection(name: "  Suez, 1956 \n")
        context.insert(source)
        let file = NativeCollectionSerializer.makeFile(from: source, includeNotes: false,
                                                       resolveNoteTexts: { _ in [] })
        #expect(file.name == "  Suez, 1956 \n", "the file must carry the name as it was, or this tests nothing")
        let imported = NativeCollectionSerializer.apply(file, into: context)
        #expect(imported.name == "Suez, 1956", "the import kept the padding: \(imported.name.debugDescription)")
        withExtendedLifetime(container) {}
    }

    /// The Add to Collection picker's search read the raw name, so "untitled" found no unnamed collection though its
    /// row read "Untitled Collection" (the 2026-09-28 audit, from #1359's round 2).
    @Test("The Add to Collection search matches the name each row prints")
    func pickerSearchMatchesTheListedName() throws {
        #expect(CollectionEditorNaming.listNameMatches(savedName: "", searchText: "untitled"))
        #expect(CollectionEditorNaming.listNameMatches(savedName: " \n", searchText: "Untitled Coll"))
        #expect(CollectionEditorNaming.listNameMatches(savedName: "  Suez Crisis ", searchText: "suez c"))
        #expect(!CollectionEditorNaming.listNameMatches(savedName: "Berlin", searchText: "untitled"))
        let text = try source("Collections/CollectionPickerSheet.swift")
        let anchor = try #require(text.range(of: "private var filtered: [Collection] {"),
                                  "CollectionPickerSheet.filtered is gone — moved or renamed?")
        let body = try #require(WindowTargetingTests.balancedBlock(in: text, from: anchor.lowerBound))
        #expect(body.contains("CollectionEditorNaming.listNameMatches(savedName: $0.name, searchText: searchText)"),
                "the picker's search does not match through listNameMatches:\n\(body)")
        #expect(!body.contains("$0.name.localizedCaseInsensitiveContains"), "the picker still searches the raw name")
    }
}

// MARK: - CollectionPickerRowTests (#1593)

/// The Add to Collection picker took a smart collection's tap and confirmed "Added", though that collection's
/// preview, every export, its Archives Visit list and its static snapshot are built from its saved search and
/// never showed the document (#1593). These seed a static and a smart collection and ask which row accepts.
///
/// Version history:
///   1.0 — 2026-10-09: #1593 — initial implementation
@MainActor
@Suite("Add to Collection lists a smart collection and does not take its tap (#1593)")
struct CollectionPickerRowTests {

    @Test("A static collection's row takes the document; a smart collection's says what it is and does not")
    func smartCollectionsDoNotTakeEntries() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let fixed = Collection(name: "Suez Crisis")
        let smart = Collection(name: "Berlin, as searched")
        smart.savedSearchId = UUID()
        context.insert(fixed)
        context.insert(smart)
        // One hand-added document in each: the count the picker printed for both.
        for collection in [fixed, smart] {
            _ = CollectionDocumentDiscovery.appendToCollection(
                documentId: "d12", volumeId: "frus1955-57v16", collection: collection, modelContext: context)
        }
        try context.save()
        #expect(fixed.documentCount == 1)
        #expect(smart.documentCount == 1)

        let fixedRow = CollectionPickerRow(fixed)
        #expect(fixedRow.takesEntries)
        #expect(fixedRow.caption == "1 document")
        #expect(fixedRow.name == "Suez Crisis")

        let smartRow = CollectionPickerRow(smart)
        #expect(!smartRow.takesEntries, "a smart collection's entries are ignored by everything it produces")
        #expect(smartRow.caption == "Smart collection. Its documents come from its saved search.")
        #expect(smartRow.name == "Berlin, as searched", "the row is still listed, under its own name")

        // Unlinking the search makes it an ordinary collection again, and its row takes the tap.
        smart.savedSearchId = nil
        #expect(CollectionPickerRow(smart).takesEntries)
        #expect(CollectionPickerRow(smart).caption == "1 document")
        withExtendedLifetime(container) {}
    }

    @Test("The count line says one and many")
    func captionCounts() {
        #expect(CollectionPickerRow(savedName: "A", documentCount: 0, isSmart: false).caption == "0 documents")
        #expect(CollectionPickerRow(savedName: "A", documentCount: 1, isSmart: false).caption == "1 document")
        #expect(CollectionPickerRow(savedName: "A", documentCount: 12, isSmart: false).caption == "12 documents")
        // A smart collection's count of hand-added entries is not what it holds, so it is not printed.
        #expect(!CollectionPickerRow(savedName: "A", documentCount: 12, isSmart: true).caption.contains("12"))
    }

    /// The view's half, read from the source since nothing hosts the picker (see `pickerRowUsesListName`): the row
    /// is disabled by the row's answer, and the add itself returns early on it.
    @Test("The picker's row is disabled, and its add refused, by the row's answer")
    func pickerAsksTheRow() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Collections/CollectionPickerSheet.swift"), encoding: .utf8)
        let rowStart = try #require(source.range(of: "private func collectionRow(_ collection: Collection) -> some View {"))
        let rowEnd = try #require(source.range(of: "// MARK: - macOS Body", range: rowStart.upperBound..<source.endIndex))
        let row = source[rowStart.upperBound..<rowEnd.lowerBound]
        #expect(row.contains(".disabled(!row.takesEntries)"))
        #expect(row.contains("Text(row.caption)"))

        let addStart = try #require(source.range(of: "private func addDocument(to collection: Collection) {"))
        let addBody = try #require(WindowTargetingTests.balancedBlock(in: source, from: addStart.lowerBound))
        let guardLine = try #require(addBody.range(of: "guard CollectionPickerRow(collection).takesEntries else { return }"))
        // Before either branch that writes.
        let excerpt = try #require(addBody.range(of: "CollectionExcerpts.appendToCollection("))
        let document = try #require(addBody.range(of: "CollectionDocumentDiscovery.appendToCollection("))
        #expect(guardLine.lowerBound < excerpt.lowerBound && guardLine.lowerBound < document.lowerBound)
    }
}

// MARK: - SmartCollectionRuleTests (#1619)

/// A smart collection's preview, every export, its Archives Visit list and its static snapshot are built from its saved
/// search, which ignores what a reader adds by hand. #1593 stopped the Add to Collection picker taking it; both collection
/// editors went on taking documents, section headings, note blocks and passages, listing and counting them, and both
/// Collections lists printed a smart collection's count of them, "0 documents" for a search of hundreds (#1619).
///
/// The rule, the three appends both editors call and the Archives Visit seed are called here. The controls that call them
/// are in views nothing in this target hosts (the iOS editor's two Add menus, the Mac window's toolbar and its Collection
/// menu, the lists' rows), so their half is read from source: each control's own modifiers, found by the call that holds
/// its label's key, never a window of text, and each gated control inside its gate's braces, not merely after it.
///
/// Version history:
///   1.0 — #1619: initial implementation
///   1.1 — #1619 review, round 1: the scans read a control's place inside its gate and its `else`, where they read only
///          the order; the views' `takesHandAddedEntries` is read where it is defined; and `aLinkCanAlwaysBeUndone`
///   1.2 — #1687: `projectHomeSaysSmart`, Project Home's Collections sheet, which the two lists' change left
///   1.3 — #1687, decision 70: `theMacPopoverLinks`, the Mac Collections window's Link to Saved Search…
@MainActor
@Suite("A smart collection takes no hand-added entry, and the lists say it is smart (#1619)")
struct SmartCollectionRuleTests {

    private static let volume = "frus1955-57v16"

    /// A static and a smart collection, each holding one hand-added document, the second linked to a search afterwards,
    /// as a collection is when it is linked after it was built.
    private static func pair(in context: ModelContext) throws -> (fixed: Collection, smart: Collection) {
        let fixed = Collection(name: "Suez Crisis")
        let smart = Collection(name: "Berlin, as searched")
        context.insert(fixed)
        context.insert(smart)
        for collection in [fixed, smart] {
            _ = CollectionDocumentDiscovery.appendToCollection(
                documentId: "d12", volumeId: volume, collection: collection, modelContext: context)
        }
        smart.savedSearchId = UUID()
        try context.save()
        return (fixed, smart)
    }

    /// Every `CollectionEntry` the store holds, saved or not: what a refused append must leave as it was.
    private static func entryCount(in context: ModelContext) throws -> Int {
        try context.fetchCount(FetchDescriptor<CollectionEntry>())
    }

    private static func capture() -> CollectionExcerptCapture {
        CollectionExcerptCapture(text: "A passage.", volumeId: volume, documentId: "d12", start: 0, end: 10,
                                 renderingVersion: nil, colorTag: nil)
    }

    // MARK: The rule and its words

    @Test("A collection takes hand-added entries only while it has no saved search")
    func theRule() {
        #expect(SmartCollectionRule.takesHandAddedEntries(savedSearchId: nil))
        #expect(!SmartCollectionRule.takesHandAddedEntries(savedSearchId: UUID()))
    }

    @Test("The editors' sentence is the picker's, and the lists say Smart collection")
    func theWords() {
        #expect(SmartCollectionRule.sentence == "Smart collection. Its documents come from its saved search.")
        #expect(CollectionPickerRow(savedName: "A", documentCount: 3, isSmart: true).caption == SmartCollectionRule.sentence)
        #expect(SmartCollectionRule.listLabel == "Smart collection")
    }

    // MARK: The three appends both editors call

    @Test("Add Documents writes nothing to a smart collection and says so; unlinked, the collection takes them again")
    func documentsAreRefused() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (fixed, smart) = try Self.pair(in: context)
        let documents = [(documentId: "d13", volumeId: Self.volume), (documentId: "d14", volumeId: Self.volume)]

        var smartOutline = CollectionEntryOrdering.modelOrder(of: smart)
        let before = try Self.entryCount(in: context)
        #expect(!CollectionDocumentDiscovery.appendEntries(documents, collection: smart, sortedEntries: &smartOutline,
                                                            modelContext: context))
        #expect(try Self.entryCount(in: context) == before, "a refused append inserted entries")
        #expect(smartOutline.count == 1, "a refused append grew the outline to \(smartOutline.count)")

        var fixedOutline = CollectionEntryOrdering.modelOrder(of: fixed)
        #expect(CollectionDocumentDiscovery.appendEntries(documents, collection: fixed, sortedEntries: &fixedOutline,
                                                           modelContext: context))
        try context.save()
        #expect(fixed.documentCount == 3 && fixedOutline.count == 3)

        // The entries a collection held before it was linked count again once it is unlinked, and it takes more.
        smart.savedSearchId = nil
        #expect(CollectionDocumentDiscovery.appendEntries(documents, collection: smart, sortedEntries: &smartOutline,
                                                           modelContext: context))
        try context.save()
        #expect(smart.documentCount == 3)
        withExtendedLifetime(container) {}
    }

    @Test("Add Section Heading and Add Note Block add nothing to a smart collection")
    func blocksAreRefused() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (fixed, smart) = try Self.pair(in: context)
        for kind in [CollectionEntryKind.heading, .prose] {
            var outline = CollectionEntryOrdering.modelOrder(of: smart)
            let before = try Self.entryCount(in: context)
            let added = CollectionEntryOrdering.appendBlock(kind: kind, to: smart, outline: &outline,
                                                            modelContext: context)
            #expect(added == nil, "a smart collection took a \(kind) block")
            #expect(try Self.entryCount(in: context) == before && outline.count == 1)
        }
        var fixedOutline = CollectionEntryOrdering.modelOrder(of: fixed)
        let heading = CollectionEntryOrdering.appendBlock(kind: .heading, to: fixed, outline: &fixedOutline,
                                                          modelContext: context)
        #expect(heading?.entryKind == .heading && fixedOutline.count == 2)
        withExtendedLifetime(container) {}
    }

    @Test("Add Highlighted Passages and Insert as Excerpt add nothing to a smart collection")
    func passagesAreRefused() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (fixed, smart) = try Self.pair(in: context)
        var smartOutline = CollectionEntryOrdering.modelOrder(of: smart)
        let before = try Self.entryCount(in: context)
        #expect(!CollectionExcerpts.append([Self.capture()], to: smart, sortedEntries: &smartOutline,
                                           modelContext: context))
        #expect(try Self.entryCount(in: context) == before && smartOutline.count == 1)

        var fixedOutline = CollectionEntryOrdering.modelOrder(of: fixed)
        #expect(CollectionExcerpts.append([Self.capture()], to: fixed, sortedEntries: &fixedOutline,
                                          modelContext: context))
        #expect(fixedOutline.last?.entryKind == .excerpt && fixedOutline.count == 2)
        withExtendedLifetime(container) {}
    }

    // MARK: Add to Archives Visit (#1558's reading)

    /// The item resolved a smart collection through `try?` and returned without a word when the search could not run,
    /// so it did nothing and said nothing. The seed now throws the export's own error, whose text the alert shows.
    @Test("Add to Archives Visit says why a smart collection's search cannot run; a static collection resolves as before")
    func archivesVisitSaysWhy() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (fixed, smart) = try Self.pair(in: context)
        let appState = AppState()   // no search service: the state before the index has opened
        await #expect(throws: CollectionResolveError.searchServiceUnavailable) {
            _ = try await TripPacketSeed.resolve(collection: smart, appState: appState, modelContext: context)
        }
        #expect(CollectionResolveError.searchServiceUnavailable.localizedDescription
                == "Search is not ready yet. Try again in a moment.")
        let documents = try await TripPacketSeed.resolve(collection: fixed, appState: appState, modelContext: context)
        #expect(documents.map(\.documentId) == ["d12"])
        withExtendedLifetime(container) {}
    }

    // MARK: The views' half, read from source

    private static func source(_ path: String) throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent(path), encoding: .utf8)
    }

    /// The braces of the declaration that `header` opens in `source`.
    private static func block(_ header: String, in source: String) throws -> Range<String.Index> {
        let start = try #require(source.range(of: header), "no «\(header)» — re-derive this test")
        let block = try #require(WindowTargetingTests.balancedBlock(in: source, from: start.lowerBound))
        return block.startIndex..<block.endIndex
    }

    /// The braces of the statement that `opener` (an `if …`, its brace included) starts at its first match in `range`.
    private static func block(opening opener: String, in range: Range<String.Index>, of source: String,
                              _ place: String) throws -> Range<String.Index> {
        let start = try #require(source.range(of: opener, range: range), "\(place): no «\(opener)» — re-derive this test")
        let block = try #require(WindowTargetingTests.balancedBlock(in: source, from: start.lowerBound))
        return block.startIndex..<block.endIndex
    }

    /// The braces of the `else` that directly follows the block ending at `end`, or `nil` when none does.
    private static func elseBlock(after end: String.Index, of source: String) -> Range<String.Index>? {
        let at = skipBlanks(end, in: source)
        guard source[at...].hasPrefix("else {"),
              let block = WindowTargetingTests.balancedBlock(in: source, from: at) else { return nil }
        return block.startIndex..<block.endIndex
    }

    private static func skipBlanks(_ index: String.Index, in source: String) -> String.Index {
        var at = index
        while at < source.endIndex, source[at].isWhitespace { at = source.index(after: at) }
        return at
    }

    private static func isIdentifier(_ character: Character) -> Bool {
        character.isLetter || character.isNumber || character == "_"
    }

    /// Just past the call whose name ends at `index`: its argument list, its trailing closure and a `label:` closure,
    /// whichever it has.
    private static func callEnd(after index: String.Index, in source: String) -> String.Index? {
        var end = index
        var next = skipBlanks(end, in: source)
        if next < source.endIndex, source[next] == "(" {
            guard let arguments = WindowTargetingTests.balancedBlock(in: source, from: next, open: "(", close: ")")
            else { return nil }
            end = arguments.endIndex
            next = skipBlanks(end, in: source)
        }
        if next < source.endIndex, source[next] == "{" {
            guard let closure = WindowTargetingTests.balancedBlock(in: source, from: next) else { return nil }
            end = closure.endIndex
            next = skipBlanks(end, in: source)
            if source[next...].hasPrefix("label:") {
                let open = skipBlanks(source.index(next, offsetBy: 6), in: source)
                guard let label = WindowTargetingTests.balancedBlock(in: source, from: open) else { return nil }
                end = label.endIndex
            }
        }
        return end
    }

    /// The modifiers chained onto the innermost `name` call in `range` that holds the quoted `key`, each as its name and
    /// its arguments with their whitespace collapsed: `disabled(!takesHandAddedEntries)`.
    private static func modifiers(ofCall name: String, holding key: String, in range: Range<String.Index>,
                                  of source: String) throws -> [String] {
        let keyAt = try #require(source.range(of: "\"\(key)\"", range: range), "no «\(key)» here — re-derive this test")
        var searchEnd = keyAt.lowerBound
        while let found = source.range(of: name, options: .backwards, range: range.lowerBound..<searchEnd) {
            searchEnd = found.lowerBound
            let before = found.lowerBound > source.startIndex ? source[source.index(before: found.lowerBound)] : " "
            let after = found.upperBound < source.endIndex ? source[found.upperBound] : " "
            guard !isIdentifier(before), !isIdentifier(after),
                  let end = callEnd(after: found.upperBound, in: source), end >= keyAt.upperBound else { continue }
            var modifiers: [String] = []
            var at = skipBlanks(end, in: source)
            while at < source.endIndex, source[at] == "." {
                var nameEnd = source.index(after: at)
                while nameEnd < source.endIndex, isIdentifier(source[nameEnd]) { nameEnd = source.index(after: nameEnd) }
                var modifierEnd = nameEnd
                if nameEnd < source.endIndex, source[nameEnd] == "(",
                   let arguments = WindowTargetingTests.balancedBlock(in: source, from: nameEnd, open: "(", close: ")") {
                    modifierEnd = arguments.endIndex
                }
                modifiers.append(String(source[source.index(after: at)..<nameEnd])
                                 + source[nameEnd..<modifierEnd].split(whereSeparator: \.isWhitespace).joined(separator: " "))
                at = skipBlanks(modifierEnd, in: source)
            }
            return modifiers
        }
        Issue.record("no \(name) call holds «\(key)»")
        return []
    }

    /// Checks the four hand-add controls of the menu in `range` against `refused` (the disabling argument a smart
    /// collection must trip) and `passagesRefused` (Add Passages', which also needs a document), and that the Apparatus
    /// menu, keyed `apparatus`, is not disabled by the rule.
    private static func expectHandAddsRefused(in range: Range<String.Index>, of source: String, where place: String,
                                              keys: [String], passages: String, apparatus: String,
                                              refused: String, passagesRefused: String) throws {
        for key in keys {
            let modifiers = try Self.modifiers(ofCall: "Button", holding: key, in: range, of: source)
            #expect(modifiers.contains("disabled(\(refused))"), "\(place): «\(key)» is modified only by \(modifiers)")
        }
        let passageModifiers = try Self.modifiers(ofCall: "Button", holding: passages, in: range, of: source)
        #expect(passageModifiers.contains("disabled(\(passagesRefused))"),
                "\(place): «\(passages)» is modified only by \(passageModifiers)")
        let apparatusModifiers = try Self.modifiers(ofCall: "Menu", holding: apparatus, in: range, of: source)
        #expect(!apparatusModifiers.joined().contains("takesHandAddedEntries"),
                "\(place): a smart collection's exports build its apparatus, but the menu is gated: \(apparatusModifiers)")
    }

    @Test("Both iOS Add menus, the Mac window's Add menu and its Collection menu disable the four hand-added kinds")
    func everyAddMenuAsksTheRule() throws {
        let editor = try Self.source("FRUSExplorer/Collections/CollectionEditorView.swift")
        for menu in ["private var iPhoneAddMenu: some View {", "private var iPadAddMenu: some View {"] {
            try Self.expectHandAddsRefused(
                in: try Self.block(menu, in: editor), of: editor, where: menu,
                keys: ["collection.editor.addDocuments.button", "collection.add.heading", "collection.add.prose"],
                passages: "collection.add.highlights", apparatus: "collection.add.apparatus",
                refused: "!takesHandAddedEntries", passagesRefused: "orderedDocumentKeys.isEmpty || !takesHandAddedEntries")
        }
        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        try Self.expectHandAddsRefused(
            in: try Self.block("private var toolbarContent: some ToolbarContent {", in: mac), of: mac,
            where: "the Mac window's toolbar",
            keys: ["collection.ribbon.addDocuments", "collection.add.heading", "collection.add.prose"],
            passages: "collection.ribbon.addPassages", apparatus: "collection.add.apparatus",
            refused: "!takesHandAddedEntries", passagesRefused: "orderedDocumentKeys.isEmpty || !takesHandAddedEntries")
        #expect(mac.contains("takesHandAddedEntries: takesHandAddedEntries,"),
                "the Mac window does not hand the rule to its Collection menu")
        let app = try Self.source("FRUSExplorer/App/FRUSExplorerApp.swift")
        try Self.expectHandAddsRefused(
            in: try Self.block("struct CollectionMenuContent: View {", in: app), of: app, where: "the Collection menu",
            keys: ["menu.collection.addDocuments", "menu.collection.addHeading", "menu.collection.addProse"],
            passages: "menu.collection.addHighlights", apparatus: "menu.collection.apparatus",
            refused: "detail?.takesHandAddedEntries != true",
            passagesRefused: "detail?.hasDocuments != true || detail?.takesHandAddedEntries != true")
        // Every gate above reads the view's `takesHandAddedEntries`, which asks the rule of the model, so a link made on
        // another device counts.
        for (name, text) in [("the iOS editor", editor), ("the Mac window", mac)] {
            let property = try Self.block("private var takesHandAddedEntries: Bool {", in: text)
            let code = text[property].split(separator: "\n")
                .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
            #expect(code.contains("SmartCollectionRule.takesHandAddedEntries(savedSearchId: collection.savedSearchId)"),
                    "\(name)'s takesHandAddedEntries does not ask the rule of its collection: \(text[property])")
        }
    }

    @Test("Both editors open a smart collection's Contents with the picker's sentence, and offer no Insert as Excerpt")
    func bothEditorsSayWhy() throws {
        let editor = try Self.source("FRUSExplorer/Collections/CollectionEditorView.swift")
        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        for (name, text) in [("the iOS editor", editor), ("the Mac window", mac)] {
            let contents = try Self.block("private var documentsSection: some View {", in: text)
            let gate = try Self.block(opening: "if !takesHandAddedEntries {", in: contents, of: text, name)
            let notice = try #require(text.range(of: "Label(SmartCollectionRule.sentence, systemImage: \"bolt.fill\")",
                                                 range: contents), "\(name)'s Contents does not print the sentence")
            #expect(gate.contains(notice.lowerBound), "\(name)'s sentence is drawn outside the rule's gate")
            // The gate closes before the empty outline's branch opens, so a smart collection with entries says it too.
            let empty = try #require(text.range(of: "if sortedEntries.isEmpty {", range: contents))
            #expect(gate.upperBound <= empty.lowerBound, "\(name) says what a smart collection is only while it is empty")
            let excerpts = text.components(separatedBy: "onInsertExcerpt:").count - 1
            #expect(excerpts == 1 && text.contains(
                "onInsertExcerpt: takesHandAddedEntries ? { capture in appendExcerpts([capture]) } : nil"),
                    "\(name) hands the inspector an Insert as Excerpt a smart collection would take")
        }
        // The sentence it replaces, which showed only while a smart collection was empty, is gone from the code.
        #expect(!editor.split(separator: "\n").contains { $0.contains("localized: \"collection.editor.docs.smartEmpty\"") })
        let addDocuments = try Self.block("private var addDocumentsSection: some View {", in: editor)
        let gate = try Self.block(opening: "if takesHandAddedEntries {", in: addDocuments, of: editor, "Add Documents")
        let section = try #require(editor.range(of: "Section {", range: addDocuments))
        #expect(gate.contains(section.lowerBound), "the Add Documents section is drawn for a smart collection")
    }

    @Test("Both Collections lists print Smart collection where a smart collection's count was")
    func theListsSaySmart() throws {
        let list = try Self.source("FRUSExplorer/Collections/CollectionListView.swift")
        let row = try Self.block("private struct CollectionRow: View {", in: list)
        let smart = try Self.block(opening: "if collection.savedSearchId != nil {", in: row, of: list, "the list's row")
        #expect(list[smart].contains("Label(SmartCollectionRule.listLabel, systemImage: \"bolt.fill\")"),
                "the Collections list's row does not say Smart collection for a smart collection")
        let counted = try #require(Self.elseBlock(after: smart.upperBound, of: list), "the row's smart branch has no else")
        #expect(list[counted].contains("let count = collection.documentCount"), "the row's count is not the else of its label")

        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        let picker = try Self.block("private var collectionPickerMenu: some View {", in: mac)
        #expect(mac[picker].contains(
            "let contents = c.savedSearchId == nil ? c.documentCount.formatted() : SmartCollectionRule.listLabel"),
                "the picker's menu prints a smart collection's count")
        #expect(mac[picker].contains("Text(verbatim: \"\\(collectionDisplayName(c))  ·  \\(contents)\")"))
        let labelCount = try Self.block(opening: "if c.savedSearchId == nil {", in: picker, of: mac, "the picker's label")
        #expect(mac[labelCount].contains("Text(verbatim: c.documentCount.formatted())"))
        let labelSmart = try #require(Self.elseBlock(after: labelCount.upperBound, of: mac), "the picker's label has no else")
        #expect(mac[labelSmart].contains("Image(systemName: \"bolt.fill\")")
                && mac[labelSmart].contains(".accessibilityLabel(SmartCollectionRule.listLabel)"),
                "the picker's label marks a smart collection with nothing VoiceOver reads")
        let manage = try Self.block("private struct ManageCollectionRow: View {", in: mac)
        let manageCount = try Self.block(opening: "if collection.savedSearchId == nil {", in: manage, of: mac, "the row")
        #expect(mac[manageCount].contains("Text(verbatim: collection.documentCount.formatted())"))
        let manageSmart = try #require(Self.elseBlock(after: manageCount.upperBound, of: mac), "the row has no else")
        #expect(mac[manageSmart].contains("Label(SmartCollectionRule.listLabel, systemImage: \"bolt.fill\")"),
                "Manage Collections' row prints a smart collection's count")
    }

    /// Project Home's Collections sheet counted a smart collection's hand-added documents, so most read "0 documents"
    /// (#1687). It is Project Home's on every platform. The count it prints for an ordinary collection is the one that
    /// seeds the project's leads, and stays.
    @Test("Project Home's Collections sheet prints Smart collection where a smart collection's count was")
    func projectHomeSaysSmart() throws {
        let home = try Self.source("FRUSExplorer/ProjectContext/ProjectHomeView.swift")
        let info = try Self.block("private func collectionInfo(_ collection: Collection) -> some View {", in: home)
        let smart = try Self.block(opening: "if collection.savedSearchId != nil {", in: info, of: home,
                                   "Project Home's collection row")
        #expect(home[smart].contains("Label(SmartCollectionRule.listLabel, systemImage: \"bolt.fill\")"),
                "Project Home's collection row does not say Smart collection for a smart collection")
        #expect(!home[smart].contains("docCount"), "the smart branch counts entries")
        let counted = try #require(Self.elseBlock(after: smart.upperBound, of: home), "the row's smart branch has no else")
        #expect(home[counted].contains("project.collections.manage.docCount.other"),
                "an ordinary collection's count is not the else of its label")
        #expect(home[counted].contains(".filter { $0.entryKind == .document"),
                "the count is no longer the distinct documents that seed the project's leads")
    }

    /// A smart collection takes nothing by hand, so its link must always be undoable, its saved search found or not.
    /// The rows showed Unlink only while the linked search could be found, and the Mac's Collections window had no
    /// Smart Collection rows at all (#1619 review).
    @Test("Both settings surfaces offer Unlink for any linked collection, its saved search found or not")
    func aLinkCanAlwaysBeUndone() throws {
        let editor = try Self.source("FRUSExplorer/Collections/CollectionEditorView.swift")
        let rows = try Self.block("private var smartCollectionRows: some View {", in: editor)
        // The link alone opens the rows, with no clause that also needs the saved search.
        let linked = try Self.block(opening: "if let searchId = collection.savedSearchId {", in: rows, of: editor,
                                    "the iOS editor's Smart Collection rows")
        #expect(editor[linked].contains("SmartCollectionLinkRows("), "the iOS editor's linked rows are not the shared rows")
        #expect(editor[linked].contains("onUnlink: { linkSavedSearch(nil) })"))

        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        let popover = try Self.block("private var macCollectionSettingsForm: some View {", in: mac)
        let macLinked = try Self.block(opening: "if let searchId = collection.savedSearchId {", in: popover, of: mac,
                                       "the Mac's ⚙ popover")
        #expect(mac[macLinked].contains("SmartCollectionLinkRows("), "the Mac's ⚙ popover shows no Smart Collection rows")
        #expect(mac[macLinked].contains(
            "if CollectionEditorCommit.savedSearch(nil, to: collection) { try? modelContext.save() }"),
                "the Mac popover's Unlink does not commit the unlink")

        // The shared rows hold one Unlink, outside the branch that needs the saved search's name.
        let shared = try Self.block("struct SmartCollectionLinkRows: View {", in: editor)
        let named = try Self.block(opening: "if let savedSearchName {", in: shared, of: editor, "the shared rows")
        let unlink = try #require(editor.range(
            of: "Button(String(localized: \"collection.editor.smart.unlink\", defaultValue: \"Unlink\"), action: onUnlink)",
            range: shared), "the shared rows have no Unlink that calls onUnlink")
        #expect(!named.contains(unlink.lowerBound), "Unlink is drawn only while the saved search can be found")
        #expect(editor[shared].components(separatedBy: "\"collection.editor.smart.unlink\"").count - 1 == 1)
    }

    /// On the Mac a collection could be linked to a saved search only while Add to Collection's New Collection created
    /// it: the Collections window's ⚙ popover showed a linked collection's rows and nothing that makes a link (#1687,
    /// decision 70 of the 2026-10-14 plan of record). The popover now draws the editor's Link to Saved Search…, which
    /// closes the popover and has the pane open the editor's picker, and the link commits through the editor's rule.
    /// No test target runs the Mac's views, so this reads their shape, each piece inside the declaration that holds it;
    /// the Mac check copy is where the link was made.
    @Test("The Mac's ⚙ popover links a collection that is not linked, with the editor's button and picker (#1687)")
    func theMacPopoverLinks() throws {
        let editor = try Self.source("FRUSExplorer/Collections/CollectionEditorView.swift")
        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")

        // Both settings surfaces draw the one button for a collection that is not linked.
        let rows = try Self.block("private var smartCollectionRows: some View {", in: editor)
        let editorLinked = try Self.block(opening: "if let searchId = collection.savedSearchId {", in: rows, of: editor,
                                          "the iOS editor's Smart Collection rows")
        let editorUnlinked = try #require(Self.elseBlock(after: editorLinked.upperBound, of: editor),
                                          "the iOS editor's linked rows have no else")
        #expect(editor[editorUnlinked].contains(
            "SmartCollectionLinkButton(hasSavedSearches: !allSavedSearches.isEmpty) {\n                    showLinkSavedSearch = true"),
                "the iOS editor's unlinked row is not the shared button")

        let popover = try Self.block("private var macCollectionSettingsForm: some View {", in: mac)
        let macLinked = try Self.block(opening: "if let searchId = collection.savedSearchId {", in: popover, of: mac,
                                       "the Mac's ⚙ popover")
        let macUnlinked = try #require(Self.elseBlock(after: macLinked.upperBound, of: mac),
                                       "the Mac's ⚙ popover offers nothing for a collection that is not linked")
        #expect(mac[macUnlinked].contains("SmartCollectionLinkButton(hasSavedSearches: !allSavedSearches.isEmpty) {"),
                "the Mac's ⚙ popover does not draw the shared button")
        #expect(mac[macUnlinked].contains("opensLinkPickerOnClose = true"), "the button does not ask for the picker")
        #expect(mac[macUnlinked].contains("showCollectionSettingsPopover = false"), "the button leaves the popover open")

        // The popover's going opens the picker, and only when the button asked for it.
        let popoverCall = try #require(mac.range(of: ".popover(isPresented: $showCollectionSettingsPopover, arrowEdge: .top) {"),
                                       "the ⚙ button no longer presents the popover")
        let popoverBody = try #require(WindowTargetingTests.balancedBlock(in: mac, from: popoverCall.lowerBound))
        let onClose = try #require(popoverBody.range(of: ".onDisappear {"), "nothing follows the popover's going")
        let asked = try #require(popoverBody.range(of: "guard opensLinkPickerOnClose else { return }", range: onClose.upperBound..<popoverBody.endIndex))
        let opens = try #require(popoverBody.range(of: "showLinkSavedSearch = true", range: asked.upperBound..<popoverBody.endIndex),
                                 "the popover's going does not open the picker")
        #expect(asked.upperBound < opens.lowerBound)

        // The pane presents the editor's picker and commits the link as the popover's Unlink does.
        let sheetCall = try #require(mac.range(of: ".sheet(isPresented: $showLinkSavedSearch) {"), "the pane presents no picker")
        let sheet = try #require(WindowTargetingTests.balancedBlock(in: mac, from: sheetCall.lowerBound))
        #expect(sheet.contains("LinkSavedSearchPicker(\n                savedSearches: allSavedSearches,"))
        #expect(sheet.contains("if CollectionEditorCommit.savedSearch(searchId, to: collection) { try? modelContext.save() }"),
                "the Mac's link is not committed through the editor's rule")

        // The editor opens the same picker and links through `linkSavedSearch`.
        let editorSheet = try Self.block("private var linkSavedSearchSheet: some View {", in: editor)
        #expect(editor[editorSheet].contains("LinkSavedSearchPicker("))
        #expect(editor[editorSheet].contains("linkSavedSearch(searchId)"))

        // One button and one picker: their keys are declared in the shared views alone.
        let button = try Self.block("struct SmartCollectionLinkButton: View {", in: editor)
        #expect(editor[button].contains(".accessibilityIdentifier(\"collection.editor.smart.link\")"),
                "`CollectionEditorTitleTests` finds the button by this identifier")
        #expect(editor[button].contains(".disabled(!hasSavedSearches)"))
        // On the Mac the dimmed button's line names the Search window, which the Mac has in place of a Search tab.
        let macLine = try #require(editor.range(of: "localized: \"collection.editor.smart.noSearches.mac\"", range: button))
        let macBranch = try #require(editor.range(of: "#if os(macOS)", range: button))
        let otherBranch = try #require(editor.range(of: "#else", range: macBranch.upperBound..<button.upperBound))
        #expect(macBranch.upperBound < macLine.lowerBound && macLine.upperBound < otherBranch.lowerBound)
        for (key, count) in [("collection.editor.smart.link", 1), ("collection.editor.smart.picker.title", 2)] {
            #expect(editor.components(separatedBy: "localized: \"\(key)\"").count - 1 == count, "\(key) in the editor")
            #expect(!mac.contains("localized: \"\(key)\""), "the Mac window declares its own \(key)")
        }
        let picker = try Self.block("struct LinkSavedSearchPicker: View {", in: editor)
        #expect(editor[picker].components(separatedBy: "localized: \"collection.editor.smart.picker.title\"").count - 1 == 2,
                "the picker's two bodies are not in the shared picker")
    }

    @Test("Add to Archives Visit's three items show why a smart collection's search could not run")
    func archivesVisitItemsSayWhy() throws {
        let editor = try Self.source("FRUSExplorer/Collections/CollectionEditorView.swift")
        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        let items = [("private var iPhoneAddMenu: some View {", editor), ("private var iPadAddMenu: some View {", editor),
                     ("private var toolbarContent: some ToolbarContent {", mac)]
        for (menu, text) in items {
            let range = try Self.block(menu, in: text)
            let resolve = try #require(text.range(of: "let docs = try await TripPacketSeed.resolve(", range: range),
                                       "\(menu) does not resolve the collection through the seed")
            let shown = try #require(text.range(of: "} catch {\n", range: range), "\(menu) catches nothing")
            let message = try #require(text.range(of: "addToVisitError = error.localizedDescription", range: range),
                                       "\(menu) drops the seed's error")
            #expect(resolve.upperBound < shown.lowerBound && shown.upperBound < message.lowerBound)
        }
        for (name, text) in [("the iOS editor", editor), ("the Mac window", mac)] {
            #expect(text.components(separatedBy: "localized: \"archiveVisit.collection.error.title\"").count - 1 == 1,
                    "\(name) presents no alert for the seed's error")
        }
    }
}

// MARK: - SmartCollectionEntriesFromBeforeLinkTests (#1619, decision 22)

/// A smart collection's entries from before its link are listed apart, under a dimmed heading that says they are not
/// part of it because they were added before it was linked, with a button that removes them; nothing is removed without
/// the reader's tap (decision 22 of the 2026-10-14 plan of record).
///
/// Since #1619 a smart collection takes no hand-added document, heading, note block or passage, so an entry of those
/// kinds is one it held before its link; everything it produces leaves it out. Both editors had listed such entries in
/// Contents among its apparatus, with nothing to say so.
///
/// The rule, the rows Contents lists and the removal are called here, on a store. The editors that mount the section
/// and the dialog it opens are views nothing in this target hosts, so their half is read from source, each piece inside
/// the declaration that holds it.
///
/// Version history:
///   1.0 — #1619, decision 22: initial implementation
///   1.1 — #1704: `theSectionReadsAtEverySize`, and the heading's pinned colour is `Color.secondary`
@MainActor
@Suite("A smart collection's entries from before its link are marked, and go only on the reader's word (#1619)")
struct SmartCollectionEntriesFromBeforeLinkTests {

    private static let volume = "frus1955-57v16"

    /// A collection built by hand and then linked to a saved search: a chronology block (0), a document (1), a section
    /// heading (2) over a document (3), an empty note block (4), a passage (5) and a bibliography block (6), the last
    /// four inside the section.
    private static func builtThenLinked(in context: ModelContext) throws
        -> (collection: Collection, outline: [CollectionEntry]) {
        let collection = Collection(name: "Berlin, as built")
        context.insert(collection)
        var outline: [CollectionEntry] = []
        func add(_ kind: CollectionEntryKind, document: String = "", text: String? = nil,
                 block: CollectionGeneratedBlockType? = nil) {
            let entry = CollectionEntry(collectionId: collection.id, documentId: document,
                                        volumeId: document.isEmpty ? "" : volume, sortOrder: outline.count)
            entry.entryKind = kind
            entry.text = text
            entry.generatedBlockType = block?.rawValue
            entry.collection = collection
            context.insert(entry)
            outline.append(entry)
        }
        add(.generated, block: .chronology)
        add(.document, document: "d12")
        add(.heading, text: "The access routes")
        add(.document, document: "d13")
        add(.prose, text: "")
        add(.excerpt, document: "d13", text: "A passage.")
        add(.generated, block: .bibliography)
        collection.savedSearchId = UUID()
        try context.save()
        return (collection, outline)
    }

    // MARK: The rule

    @Test("A smart collection leaves out its documents, headings, notes and passages, and keeps its apparatus")
    func whatASmartCollectionLeavesOut() throws {
        let linked = UUID()
        for kind in [CollectionEntryKind.document, .heading, .prose, .excerpt] {
            #expect(SmartCollectionRule.leavesOut(kind, savedSearchId: linked), "a smart collection keeps \(kind)")
            #expect(!SmartCollectionRule.leavesOut(kind, savedSearchId: nil), "a collection with no link leaves out \(kind)")
        }
        // Its apparatus is built over the search's documents; an unknown kind is a newer build's, which may count it.
        for kind in [CollectionEntryKind.generated, .unrecognized] {
            #expect(!SmartCollectionRule.leavesOut(kind, savedSearchId: linked), "a smart collection leaves out \(kind)")
        }

        let container = try ModelContainer.makeTestContainer()
        let built = try Self.builtThenLinked(in: container.mainContext)
        let outline = built.outline
        #expect(SmartCollectionRule.entriesFromBeforeLink(in: outline, savedSearchId: built.collection.savedSearchId)
                    .map(\.id) == [1, 2, 3, 4, 5].map { outline[$0].id })
        #expect(SmartCollectionRule.entriesFromBeforeLink(in: outline, savedSearchId: nil).isEmpty)
        withExtendedLifetime(container) {}
    }

    @Test("Contents lists what a smart collection keeps, flush and never collapsed, at the entries' own places")
    func contentsListsWhatItKeeps() throws {
        let container = try ModelContainer.makeTestContainer()
        let built = try Self.builtThenLinked(in: container.mainContext)
        let outline = built.outline
        let items = CollectionOutline.linearize(outline)
        let collapsed: Set<UUID> = [outline[2].id]
        // The bibliography sits inside the section in the outline.
        #expect(items[6].depth == 1)

        let rows = CollectionOutline.contentsRows(in: items, collapsedHeadingIds: collapsed,
                                                  savedSearchId: built.collection.savedSearchId)
        #expect(rows.map(\.index) == [0, 6], "Contents lists \(rows.map(\.index))")
        #expect(rows.map(\.id) == [outline[0].id, outline[6].id])
        #expect(rows.allSatisfy { $0.depth == 0 }, "a row a smart collection keeps is indented")

        // With no link, Contents is the outline as it was: the collapsed section hides what it holds.
        let unlinked = CollectionOutline.contentsRows(in: items, collapsedHeadingIds: collapsed, savedSearchId: nil)
        let visible = CollectionOutline.visibleRows(in: items, collapsedHeadingIds: collapsed)
        #expect(unlinked.map(\.index) == [0, 1, 2])
        #expect(unlinked.map(\.index) == visible.map(\.index) && unlinked.map(\.depth) == visible.map(\.depth))
        withExtendedLifetime(container) {}
    }

    // MARK: Removing them

    @Test("Remove These Entries deletes the entries from before the link and a heading's draft, and keeps the rest")
    func removingTheEntries() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let built = try Self.builtThenLinked(in: context)
        let collection = built.collection
        var outline = built.outline
        let draft = GeneratedSummary(documentId: "", volumeId: "", promptId: UUID(), responseText: "A headnote.",
                                     authorship: .userWritten, isHeadnoteDraft: true)
        context.insert(draft)
        outline[2].headnoteSummaryId = draft.id
        try context.save()
        let fromBeforeLink = [1, 2, 3, 4, 5].map { outline[$0].id }
        let kept = [outline[0].id, outline[6].id]

        let removed = CollectionEntryOrdering.removeEntriesFromBeforeLink(of: collection, outline: &outline,
                                                                         modelContext: context)
        try context.save()
        #expect(removed == fromBeforeLink)
        #expect(outline.map(\.id) == kept)
        #expect(Set(try context.fetch(FetchDescriptor<CollectionEntry>()).map(\.id)) == Set(kept))
        #expect(try context.fetchCount(FetchDescriptor<GeneratedSummary>()) == 0, "the heading's headnote draft stayed")
        #expect(collection.savedSearchId != nil, "removing the entries touched the link")

        // A second tap has nothing to remove.
        #expect(CollectionEntryOrdering.removeEntriesFromBeforeLink(of: collection, outline: &outline,
                                                                   modelContext: context).isEmpty)
        #expect(outline.map(\.id) == kept)
        withExtendedLifetime(container) {}
    }

    /// The dialog can be open while the collection is unlinked on another device; the entries then count again.
    @Test("In a collection unlinked before the tap, those entries count again and nothing is removed")
    func anUnlinkedCollectionKeepsThem() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let built = try Self.builtThenLinked(in: context)
        var outline = built.outline
        built.collection.savedSearchId = nil
        try context.save()
        let before = try context.fetchCount(FetchDescriptor<CollectionEntry>())

        #expect(CollectionEntryOrdering.removeEntriesFromBeforeLink(of: built.collection, outline: &outline,
                                                                   modelContext: context).isEmpty)
        try context.save()
        #expect(outline.count == 7)
        #expect(try context.fetchCount(FetchDescriptor<CollectionEntry>()) == before)
        withExtendedLifetime(container) {}
    }

    // MARK: The words and the rows

    @Test("The heading, the button, the dialog and an empty note's row say what decision 22 asks")
    func theWords() {
        #expect(SmartCollectionRule.entriesFromBeforeLinkHeading
                == "Not part of the smart collection: added before it was linked to its saved search.")
        #expect(SmartCollectionRule.removeEntriesFromBeforeLink == "Remove These Entries")
        #expect(SmartCollectionRule.removeEntriesFromBeforeLinkTitle == "Remove These Entries?")
        let us = Locale(identifier: "en_US")
        #expect(SmartCollectionRule.removeEntriesFromBeforeLinkMessage(count: 1, locale: us)
                == "Removes the entry added before this collection was linked to its saved search.")
        #expect(SmartCollectionRule.removeEntriesFromBeforeLinkMessage(count: 2, locale: us)
                == "Removes the 2 entries added before this collection was linked to its saved search.")
        #expect(SmartCollectionRule.removeEntriesFromBeforeLinkMessage(count: 1_204, locale: us)
                == "Removes the 1,204 entries added before this collection was linked to its saved search.")
        #expect(SmartCollectionRule.emptyNoteBlock == "Empty note block")
    }

    @Test("A row says where a document or passage comes from; a heading and a note name no source")
    func theRowsSayWhereFrom() throws {
        let container = try ModelContainer.makeTestContainer()
        let outline = try Self.builtThenLinked(in: container.mainContext).outline
        let caption = SmartCollectionEntriesFromBeforeLink.caption(for:documentHeader:)
        // A document with an indexed header is titled by it, so its caption carries its id; one without is titled by
        // its id, so the caption carries its volume alone — the rule of its row in Contents.
        #expect(caption(outline[1], "Telegram From the Embassy in Bonn") == "d12 · \(Self.volume)")
        #expect(caption(outline[1], nil) == Self.volume)
        #expect(caption(outline[5], nil) == "d13 · \(Self.volume)")
        #expect(caption(outline[2], nil) == nil && caption(outline[4], nil) == nil)
        #expect([outline[1], outline[2], outline[4], outline[5]].map {
            SmartCollectionEntriesFromBeforeLink.systemImage(for: $0.entryKind)
        } == ["doc.text", "number", "text.alignleft", "text.quote"])
        withExtendedLifetime(container) {}
    }

    // MARK: The views' half, read from source

    private static func source(_ path: String) throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent(path), encoding: .utf8)
    }

    /// The braces of the declaration or statement that `header` opens at its first match in `range` (the whole source
    /// when `nil`).
    private static func block(_ header: String, in source: String,
                              within range: Range<String.Index>? = nil) throws -> Range<String.Index> {
        let start = try #require(source.range(of: header, range: range), "no «\(header)» — re-derive this test")
        let block = try #require(WindowTargetingTests.balancedBlock(in: source, from: start.lowerBound))
        return block.startIndex..<block.endIndex
    }

    /// `text` with its comment lines left out and every run of whitespace made one space, so a call reads the same
    /// however it is wrapped.
    private static func code(_ text: Substring) -> String {
        text.split(separator: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    @Test("Both editors list the entries apart, through one section, and Contents through contentsRows")
    func bothEditorsListThemApart() throws {
        let editor = try Self.source("FRUSExplorer/Collections/CollectionEditorView.swift")
        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        // The Mac window's list takes the heading as a row: it sets a section header on one line.
        let mounts = [
            "the iOS editor": "SmartCollectionEntriesFromBeforeLink(entries: fromBeforeLink, "
                + "documentHeaders: documentHeaders) { removeEntriesFromBeforeLink() }",
            "the Mac window": "SmartCollectionEntriesFromBeforeLink(entries: fromBeforeLink, "
                + "documentHeaders: documentHeaders, onRemove: { removeEntriesFromBeforeLink() }, headingIsRow: true)",
        ]
        for (name, text) in [("the iOS editor", editor), ("the Mac window", mac)] {
            let contents = try Self.block("private var documentsSection: some View {", in: text)
            let body = Self.code(text[contents])
            #expect(body.contains("let rows = CollectionOutline.contentsRows( in: outline, "
                                  + "collapsedHeadingIds: collapsedHeadingIds, savedSearchId: collection.savedSearchId)"),
                    "\(name)'s Contents does not list the rows contentsRows gives")
            #expect(!body.contains("CollectionOutline.visibleRows("), "\(name)'s Contents still lists every visible row")
            #expect(body.contains("let fromBeforeLink = SmartCollectionRule.entriesFromBeforeLink( "
                                  + "in: sortedEntries, savedSearchId: collection.savedSearchId)"))
            let gate = try Self.block("if !fromBeforeLink.isEmpty {", in: text, within: contents)
            #expect(Self.code(text[gate]).contains(try #require(mounts[name])),
                    "\(name) does not mount the shared section for the entries from before the link")
            // After Contents' rows, never among them.
            let rows = try #require(text.range(of: "ForEach(rows) { row in", range: contents))
            #expect(rows.upperBound < gate.lowerBound, "\(name) lists the entries from before the link above Contents")

            // The removal goes through the shared rule, then numbers and saves what is left.
            let remove = Self.code(text[try Self.block("private func removeEntriesFromBeforeLink() {", in: text)])
            let call = try #require(remove.range(of: "CollectionEntryOrdering.removeEntriesFromBeforeLink( "
                                                 + "of: collection, outline: &sortedEntries, modelContext: modelContext)"),
                                    "\(name) does not remove the entries through the shared rule")
            let finish = try #require(remove.range(of: "finishOutlineMutation()"), "\(name) does not save the removal")
            #expect(call.upperBound < finish.lowerBound)

            // An apparatus row counts a smart collection's documents no more: they are entries from before its link.
            let outlineRow = try Self.block("private func outlineRow(", in: text)
            let rowCall = try #require(text.range(of: "CollectionGeneratedEntryRow(", range: outlineRow),
                                       "\(name) has no apparatus row")
            let arguments = try #require(WindowTargetingTests.balancedBlock(in: text, from: rowCall.lowerBound,
                                                                         open: "(", close: ")"))
            #expect(Self.code(arguments).contains(
                "documentCount: takesHandAddedEntries ? sortedEntries.count { $0.entryKind == .document } : nil"),
                    "\(name)'s apparatus row counts a smart collection's documents from before its link")

            // Move Down is offered only where a listed row lies past the block, so not at Contents' last row while
            // entries from before the link follow it.
            let down = Self.code(text[try Self.block("private func canMoveVisibleRowDown(", in: text)])
            #expect(down.contains("return rows[(pos + 1)...].contains { $0.index >= blockEnd }"),
                    "\(name) offers Move Down past the rows it lists")
        }

        // On iPhone and iPad Contents' header offers the timeline only for a collection with no link, and Edit only
        // over rows it can edit.
        let contents = try Self.block("private var documentsSection: some View {", in: editor)
        let timeline = try Self.block("if takesHandAddedEntries && !sortedEntries.isEmpty {", in: editor, within: contents)
        #expect(editor[timeline].contains("showTimeline = true"))
        let edit = try Self.block("if !rows.isEmpty {", in: editor, within: contents)
        #expect(editor[edit].contains("EditButton()"))
    }

    /// Both found in the Mac check copy (2026-10-16): in the Mac window's Contents `List` a `ForEach` row is tagged with its
    /// id, the selection's type, so an entry from before the link could be selected and ↩ would open the inspector on it;
    /// and the inset list cut the heading to one line at the column's width.
    @Test("In the Mac window's list the rows refuse selection and the heading is a row, which wraps")
    func theRowsRefuseSelectionAndTheHeadingWraps() throws {
        let editor = try Self.source("FRUSExplorer/Collections/CollectionEditorView.swift")
        let section = try Self.block("struct SmartCollectionEntriesFromBeforeLink: View {", in: editor)
        let rows = try Self.block("ForEach(entries, id: \\.id) { entry in", in: editor, within: section)
        #expect(Self.code(editor[rows]) == "{ entry in row(for: entry) .selectionDisabled() }",
                "a row from before the link can be selected: \(Self.code(editor[rows]))")
        // The heading: a header in a form; the section's first row, unselectable, where the host asks for a row.
        let body = Self.code(editor[try Self.block("var body: some View {", in: editor, within: section)])
        #expect(body == "{ if headingIsRow { Section { heading .selectionDisabled() content } } "
                    + "else { Section { content } header: { heading } } }", "the section's body is \(body)")
        // `Color.secondary` since #1704, where the hierarchical `.secondary` drew the heading a level below a form header's
        // own colour; `theSectionReadsAtEverySize` says why.
        let heading = Self.code(editor[try Self.block("private var heading: some View {", in: editor, within: section)])
        #expect(heading.contains("Text(SmartCollectionRule.entriesFromBeforeLinkHeading) "
                                 + ".font(headingIsRow ? .callout.weight(.semibold) : nil) .foregroundStyle(Color.secondary) "
                                 + ".textCase(nil) .fixedSize(horizontal: false, vertical: true) "
                                 + ".accessibilityAddTraits(.isHeader)"), "the heading is \(heading)")
    }

    /// Three things #1702's visual review found on the iOS 27.0 simulators (#1704), each measured there. The heading
    /// read 1.71:1 on the grouped background, tertiary strength, where Contents' header beside it read 3.29:1: a form
    /// draws its section headers at secondary, and the hierarchical `.secondary` resolves one level below that. Remove
    /// These Entries drew its trash icon in the accent blue beside its red title, since in a form row the destructive
    /// role reds the title alone. And at the largest accessibility size on an iPhone a document row's caption, held to
    /// one line, read "d172 · frus19…".
    @Test("The heading is the secondary label colour, Remove These Entries is red throughout, and a caption wraps")
    func theSectionReadsAtEverySize() throws {
        let editor = try Self.source("FRUSExplorer/Collections/CollectionEditorView.swift")
        let section = try Self.block("struct SmartCollectionEntriesFromBeforeLink: View {", in: editor)
        // The heading names its colour, in a header and in a row alike; no hierarchical style is left on it.
        let heading = Self.code(editor[try Self.block("private var heading: some View {", in: editor, within: section)])
        #expect(heading.contains(".foregroundStyle(Color.secondary)") && !heading.contains(".foregroundStyle(.secondary)"),
                "the heading is \(heading)")
        // The button's icon is red itself, on every platform; the Mac's borderless button reds its title, as it did. (A
        // red tint on the button, the first fix tried, left the icon blue on the iPhone 17 simulator.)
        let content = Self.code(editor[try Self.block("private var content: some View {", in: editor, within: section)])
        #expect(content.contains("Label { Text(SmartCollectionRule.removeEntriesFromBeforeLink) } icon: { "
                                 + "Image(systemName: \"trash\") .foregroundStyle(.red) }"), "the button's label is \(content)")
        #expect(content.contains("#if os(macOS) .buttonStyle(.borderless) .foregroundStyle(.red) #endif .confirmationDialog("),
                "the button is styled \(content)")
        // The caption: no line limit, so it wraps; the title keeps its two lines, except at an accessibility size, where
        // it wraps whole. This pinned `.lineLimit(2)` until #1761, which found two lines holding a few words of a
        // document's title at the largest size on an iPhone 17 (a pin on language is advisory, decision 9).
        let row = Self.code(editor[try Self.block("private func row(for entry: CollectionEntry) -> some View {", in: editor,
                                                  within: section)])
        #expect(row.contains("Text(caption) .font(.caption) .foregroundStyle(.tertiary) }"), "the caption is \(row)")
        #expect(row.components(separatedBy: ".lineLimit(").count - 1 == 1
                && row.contains(".lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)"),
                "the row's line limits are \(row)")
    }

    /// From the review (2026-10-16): the Mac's toolbar Document Inspector opened on the first document or heading when
    /// nothing inspectable was selected, and in a smart collection each of those is an entry from before its link.
    @Test("On the Mac neither ↩ nor Document Inspector opens on an entry from before the link")
    func theMacInspectorSkipsThem() throws {
        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        let rule = Self.code(mac[try Self.block("private func isInspectable(_ entry: CollectionEntry) -> Bool {", in: mac)])
        #expect(rule.contains("(entry.entryKind == .document || entry.entryKind == .heading) "
                              + "&& !SmartCollectionRule.leavesOut(entry.entryKind, savedSearchId: collection.savedSearchId)"),
                "isInspectable does not leave out a smart collection's entries: \(rule)")
        // Every path that opens the inspector by kind asks it, and none asks the kinds alone.
        let byKind = Self.code(Substring(mac)).components(separatedBy: "== .document || ").count - 1
        #expect(byKind == 1, "\(byKind) places open the inspector by kind; only isInspectable should")
        let returnKey = Self.code(mac[try Self.block(".onKeyPress(.return) {", in: mac)])
        #expect(returnKey.contains("isInspectable(entry)"), "↩ opens the inspector on any document or heading")
        let toolbar = try Self.block("private var toolbarContent: some ToolbarContent {", in: mac)
        let toggle = try #require(mac.range(of: "\"collection.toolbar.inspector\"", range: toolbar))
        let button = try #require(mac.range(of: "Button {", options: .backwards, range: toolbar.lowerBound..<toggle.lowerBound))
        let action = Self.code(try #require(WindowTargetingTests.balancedBlock(in: mac, from: button.lowerBound)))
        #expect(action.components(separatedBy: "isInspectable(").count - 1 == 2,
                "Document Inspector's selection or its fallback skips the rule: \(action)")
        #expect(Self.code(mac[toolbar]).contains(".disabled(!sortedEntries.contains { isInspectable($0) })"),
                "Document Inspector is enabled by an entry it should not open")
    }

    @Test("The section removes nothing until the reader confirms, and nothing else removes the entries")
    func onlyTheReadersWordRemovesThem() throws {
        let editor = try Self.source("FRUSExplorer/Collections/CollectionEditorView.swift")
        let section = try Self.block("struct SmartCollectionEntriesFromBeforeLink: View {", in: editor)
        let content = try Self.block("private var content: some View {", in: editor, within: section)
        // The button opens the dialog and does nothing else.
        let button = try #require(editor.range(of: "Button(role: .destructive) {", range: content))
        let action = try #require(WindowTargetingTests.balancedBlock(in: editor, from: button.lowerBound))
        #expect(Self.code(action) == "{ isConfirmingRemoval = true }", "the button does more than ask: \(action)")
        // The dialog's destructive action is the only place the section calls onRemove.
        let dialog = try Self.block(".confirmationDialog(SmartCollectionRule.removeEntriesFromBeforeLinkTitle,", in: editor,
                                    within: content)
        #expect(Self.code(editor[dialog]).contains(
            "Button(SmartCollectionRule.removeEntriesFromBeforeLink, role: .destructive, action: onRemove)"))
        let uses = Self.code(editor[section]).components(separatedBy: "onRemove").count - 1
        #expect(uses == 2, "the section names onRemove \(uses) times, where its declaration and the dialog's button do")
        #expect(Self.code(editor[content]).contains(
            "Text(SmartCollectionRule.removeEntriesFromBeforeLinkMessage(count: entries.count))"))

        // The two editors' removal actions are the shared rule's only callers in the app.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let files = AppSourceTree.swiftFiles(in: root)
        try #require(files.count > 400, "read only \(files.count) source files")
        var callers: [String] = []
        for url in files {
            let text = try String(contentsOf: url, encoding: .utf8)
            let calls = Self.code(Substring(text))
                .components(separatedBy: "CollectionEntryOrdering.removeEntriesFromBeforeLink(").count - 1
            callers += Array(repeating: url.lastPathComponent, count: calls)
        }
        #expect(callers.sorted() == ["CollectionEditorView.swift", "MacCollectionManagerView.swift"],
                "the entries from before a link are removed from \(callers.sorted())")
    }
}

#if os(iOS)
// MARK: - RichTextRestingCapTests (#1360)

/// A rich-text editor that opts into a resting cap (#1360) is drawn, when nobody is editing it, as its opening lines
/// ending in an ellipsis and sized to them; editing lifts the cap, and ending the edit restores it, scrolled back to
/// the top.
///
/// Before #1360 the collection outline's prose row was a scrolling `UITextView` inside a 60–220 pt frame: a long block
/// was cut through a line at the frame's edge, and one typed in place was left scrolled to its END, because the text
/// view follows the caret and nothing scrolled it back.
///
/// Every test but those that read the Mac's code from source (no test target hosts the Mac) hosts the REAL
/// ``RichTextEditor`` in a key window of the test host's own scene and drives it through UIKit's own focus and typing
/// calls — and the formatting bar's own actions — so the delegate wiring and SwiftUI's sizing are what is under test,
/// not a copy of them. The measurements not taken from the code under test come from probe text views given the same
/// text: the uncapped height, the yardstick that says the cap actually removed something, and the capped height at a
/// width the editor is not laid out at. Where a test's claim is about what the block DRAWS — an ellipsis — it renders
/// the text view and asks Vision what it reads, because nothing else can see it.
///
/// Version history:
///   1.0 — #1360: initial implementation
///   1.1 — #1360 review, round 1: a block never shrinks when editing begins; the formatting bar's colour picker and
///          link alert leave it open; paragraphs rest on an ellipsis; the size follows a width the editor is NOT laid
///          out at; the no-cap control pins SwiftUI's own sizing; titles say what is asserted, not what is drawn
///   1.2 — #1360 review, round 2: a change to a resting block is reported with its paragraph breaks; the swap leaves
///          nothing to undo; the link alert's Cancel leaves the block open only with focus; and the Mac's report path
///          and resting wiring, which no test target hosts, are read from the source
///   1.3 — #1447: the Mac's undo follow is read from the source, and the Mac report path is read from `textChanged(_:)`,
///          where `textDidChange` and an undo or redo both arrive
///   1.4 — MACCOL (#1448, #1477, #1449): a change at rest recounts; an edited block is measured at its text's width;
///          a block rests once focus has moved; the plain-text mode, read from the Mac's source and hosted on iOS
///   1.5 — Session 2026-10-28 (FRUS Explorer Light): the host gives UIKit 15 s, not 3, to put up or take down what
///          it presents, and the link-alert test waits for the alert to finish appearing; the link-alert and
///          colour-picker tests had failed at random on those waits, at `v2` as at #1785's, #1807's and #1809's heads
@MainActor
@Suite("A capped rich-text editor rests on its opening lines and lifts the cap to edit (#1360)", .serialized)
struct RichTextRestingCapTests {

    /// Four lines at rest, at least 60 pt, at most 220 pt while editing.
    static let cap = RichTextRestingCap(lines: 4, minHeight: 60, editingMaxHeight: 220)
    /// Twelve lines at rest but at most 150 pt while editing: the resting lines outgrow the editing height, as the
    /// note block's six do at AX3 (292 pt against 220) — the shape of the inversion, at the default text size.
    static let tallRestCap = RichTextRestingCap(lines: 12, minHeight: 60, editingMaxHeight: 150)
    /// The width the editor is offered.
    static let width: CGFloat = 400
    /// A block that runs well past four lines — and past 220 pt — at 400 pt.
    static let longText = String(repeating: "The allies must decide before the ministers meet whether to propose "
                                 + "an interim arrangement for the access routes. ", count: 10)
    /// Three lines at 400 pt and more at 250 pt, under the four-line cap at 400: the width decides its height.
    static let mediumText = "The allies must decide before the ministers meet whether to propose an interim "
        + "arrangement for the access routes, and when."
    /// One short line: under the cap and under the least height.
    static let shortText = "A short note."
    /// Five one-line paragraphs with a blank line between each, as `CollectionProse` splits them: at 400 pt the lines
    /// run paragraph, blank, paragraph, … so a cap of five ends on a paragraph's own last line and a cap of six on a
    /// blank line — the two places a text view's tail truncation draws no ellipsis, because the cut is not inside a
    /// paragraph.
    static let paragraphs = ["First paragraph ends here.", "Second paragraph ends here.", "Third paragraph ends here.",
                             "Fourth paragraph ends here.", "Fifth paragraph ends here."].joined(separator: "\n\n")

    @Test("At rest, a long block does not scroll, is capped at four lines truncating its tail, and is sized to them")
    func aLongBlockRestsCapped() async throws {
        let host = try RestingCapEditorHost(text: Self.longText, cap: Self.cap, width: Self.width)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        #expect(!textView.isScrollEnabled, "A resting capped editor still scrolls")
        #expect(textView.textContainer.maximumNumberOfLines == Self.cap.lines)
        #expect(textView.textContainer.lineBreakMode == .byTruncatingTail)
        let capped = RestingCapEditorHost.fittingHeight(of: textView, width: Self.width)
        let uncapped = RestingCapEditorHost.uncappedHeight(like: textView, width: Self.width)
        #expect(capped * 2 < uncapped, "The cap removed too little to test: \(capped) of \(uncapped) pt")
        let settled = await RestingCapEditorHost.settle { abs(textView.frame.height - max(capped, 60)) < 1 }
        #expect(settled, "The resting editor is \(textView.frame.height) pt tall, not its capped \(capped) pt")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    /// The drawn half of the resting claim, over the text a real block holds: paragraphs split by blank lines. Measured
    /// on the first build of #1360, a cap that fell on a blank line or on a one-line paragraph drew those lines clean,
    /// with nothing to say there was more — the complaint #1360 was filed for.
    @Test("A block of paragraphs rests on an ellipsis whether the cap falls on a blank line or on a paragraph's end",
          arguments: [5, 6])
    func paragraphsRestOnAnEllipsis(lines: Int) async throws {
        let cap = RichTextRestingCap(lines: lines, minHeight: 60, editingMaxHeight: 220)
        let host = try RestingCapEditorHost(text: Self.paragraphs, cap: cap, width: Self.width)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        let resting = max(RestingCapEditorHost.fittingHeight(of: textView, width: Self.width), cap.minHeight)
        let settled = await RestingCapEditorHost.settle { abs(textView.frame.height - resting) < 1 }
        #expect(settled, "The resting editor is \(textView.frame.height) pt tall, not its capped \(resting) pt")
        let drawn = try RestingCapEditorHost.recognizedLines(in: textView)
        #expect(drawn.first == "First paragraph ends here.", "Vision did not read the block's opening line: \(drawn)")
        #expect(!drawn.contains { $0.hasPrefix("Fifth") }, "The resting block drew its last paragraph: \(drawn)")
        let last = drawn.last ?? ""
        #expect(last.hasSuffix("...") || last.hasSuffix("…"),
                "Capped at \(lines) lines, the block's last drawn line \"\(last)\" ends in no ellipsis: \(drawn)")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    /// The paragraph breaks a resting block DRAWS differently are a layout matter: the text the reader edits, and the
    /// text the editor reports, keep every one, and swapping them leaves nothing to undo.
    @Test("Editing a resting block of paragraphs gets every paragraph break back, with nothing to undo, and the editor reports them")
    func editingGetsTheParagraphBreaksBack() async throws {
        let reported = ReportedText()
        let host = try RestingCapEditorHost(text: Self.paragraphs, cap: Self.cap, width: Self.width) { _, plain in
            reported.plain.append(plain)
        }
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        #expect(textView.becomeFirstResponder(), "The hosted editor could not take focus")
        #expect(textView.text == Self.paragraphs, "Editing began on text that is not the block's: \(textView.text!)")
        let undo = try #require(textView.undoManager, "The hosted editor has no undo manager to ask")
        #expect(!undo.canUndo, "Resting the block and lifting its cap left something to undo before anything was typed")
        textView.selectedRange = NSRange(location: (textView.text as NSString).length, length: 0)
        textView.insertText(" Typed.")
        #expect(reported.plain.last == Self.paragraphs + " Typed.",
                "The editor reported \(reported.plain.last.map { "\"\($0)\"" } ?? "nothing") for the typed block")
        #expect(textView.resignFirstResponder(), "The hosted editor could not give up focus")
        #expect(textView.becomeFirstResponder(), "The hosted editor could not take focus again")
        #expect(textView.text == Self.paragraphs + " Typed.", "A second edit began on changed text: \(textView.text!)")
        #expect(textView.resignFirstResponder(), "The hosted editor could not give up focus")
        #expect(reported.plain.count == 1, "Resting and lifting the cap reported \(reported.plain.count - 1) edits")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    /// A resting block can be CHANGED. On the Mac the formatting bar sits above every block and its buttons take no
    /// focus, so Bold pressed after focus left a block applies to its kept selection, on a storage that draws its
    /// paragraph breaks as line breaks. Measured on the Mac before review round 2 — a harness hosting the real editor,
    /// real clicks on the bar — the report carried U+2028 where every break was, in the RTF and in the plain text, and
    /// the block's paragraphs were saved as one. No test target hosts the Mac, and the report is shared, so this drives
    /// the same sequence through the iOS twin: a change to the resting storage, then the text-changed callback the
    /// Mac's `didChangeText` makes. ``everyReportPutsTheBreaksBack()`` pins that the Mac reports through the same code.
    @Test("A change to a resting block is reported with its paragraph breaks, and the block goes on resting")
    func aChangeToARestingBlockIsReportedWithItsParagraphBreaks() async throws {
        let reported = ReportedText()
        let host = try RestingCapEditorHost(text: Self.paragraphs, cap: Self.cap, width: Self.width) { rtf, plain in
            reported.rtf.append(rtf)
            reported.plain.append(plain)
        }
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        #expect(!textView.isFirstResponder, "The fixture's block is being edited, so it does not rest")
        #expect(textView.text.contains("\u{2028}"),
                "The resting block draws no paragraph break as a line break, so this test exercises nothing")

        // Bold over the first word of a text view without focus, then the text-changed callback: what the Mac bar's
        // Bold does to its text view (`shouldChangeText`, the storage, `didChangeText`).
        textView.textStorage.addAttribute(.font, value: UIFont.boldSystemFont(ofSize: 17),
                                          range: NSRange(location: 0, length: 5))
        textView.delegate?.textViewDidChange?(textView)

        #expect(reported.plain.count == 1, "The change was reported \(reported.plain.count) times, not once")
        let plain = reported.plain.last.map { "\"\($0)\"" } ?? "nothing"
        #expect(reported.plain.last == Self.paragraphs, "The editor reported \(plain), not the block's paragraphs")
        let rtf = try #require(reported.rtf.last ?? nil, "The editor reported no RTF")
        let stored = try #require(ProseRichText.decodedRTF(rtf), "The reported RTF does not decode")
        #expect(stored.string == Self.paragraphs,
                "The reported RTF holds \"\(stored.string)\", not the block's paragraphs")
        let font = try #require(stored.attribute(.font, at: 0, effectiveRange: nil) as? UIFont,
                                "The reported RTF carries no font on its first word")
        #expect(font.fontDescriptor.symbolicTraits.contains(.traitBold), "The reported RTF lost the change it reported")
        // The breaks went back on a copy: the block still rests, drawing them as lines.
        #expect(textView.text.contains("\u{2028}"), "Reporting the change took the resting block's line breaks away")
        #expect(textView.textContainer.maximumNumberOfLines == Self.cap.lines, "Reporting the change lifted the cap")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    @Test("Editing lifts the cap within the editing height; ending it restores the cap, scrolled back to the top")
    func editingLiftsTheCapAndEndingRestoresIt() async throws {
        let host = try RestingCapEditorHost(text: Self.longText, cap: Self.cap, width: Self.width)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        let restingHeight = max(RestingCapEditorHost.fittingHeight(of: textView, width: Self.width),
                                Self.cap.minHeight)

        #expect(textView.becomeFirstResponder(), "The hosted editor could not take focus")
        #expect(textView.isScrollEnabled, "An editor being edited does not scroll")
        #expect(textView.textContainer.maximumNumberOfLines == 0, "Editing did not lift the cap")
        let grown = await RestingCapEditorHost.settle { abs(textView.frame.height - Self.cap.editingMaxHeight) < 1 }
        #expect(grown, "While editing, the editor is \(textView.frame.height) pt, not the 220 pt editing height")

        // Where following the caret leaves a long block: scrolled down. A positive control that the offset took.
        textView.setContentOffset(CGPoint(x: 0, y: 150), animated: false)
        #expect(textView.contentOffset.y == 150, "The fixture could not scroll the editor")

        #expect(textView.resignFirstResponder(), "The hosted editor could not give up focus")
        #expect(!textView.isScrollEnabled, "The end of editing left the editor scrolling")
        #expect(textView.textContainer.maximumNumberOfLines == Self.cap.lines, "The end of editing left the cap off")
        #expect(textView.textContainer.lineBreakMode == .byTruncatingTail)
        #expect(textView.contentOffset.y == -textView.adjustedContentInset.top,
                "The end of editing left the editor scrolled to \(textView.contentOffset.y), not the top")
        let rested = await RestingCapEditorHost.settle { abs(textView.frame.height - restingHeight) < 1 }
        #expect(rested, "After editing, the editor is \(textView.frame.height) pt, not its resting \(restingHeight) pt")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    /// The cap counts LINES and the editing height POINTS, so a large enough text size puts the resting lines past the
    /// editing height: at AX3 the note block rested at 292 pt against its 220 pt ceiling, and a tap SHRANK it. The
    /// fixture reaches the same shape at the default size with a twelve-line cap and a 150 pt ceiling.
    @Test("Beginning to edit never makes a block shorter than it rested, when its resting lines outgrow the editing height")
    func editingNeverShrinksTheBlock() async throws {
        let host = try RestingCapEditorHost(text: Self.longText, cap: Self.tallRestCap, width: Self.width)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        let resting = max(RestingCapEditorHost.fittingHeight(of: textView, width: Self.width),
                          Self.tallRestCap.minHeight)
        #expect(resting > Self.tallRestCap.editingMaxHeight,
                "The fixture rests at \(resting) pt, under its \(Self.tallRestCap.editingMaxHeight) pt editing height")
        let rested = await RestingCapEditorHost.settle { abs(textView.frame.height - resting) < 1 }
        #expect(rested, "The resting editor is \(textView.frame.height) pt, not its \(resting) pt")

        #expect(textView.becomeFirstResponder(), "The hosted editor could not take focus")
        #expect(textView.textContainer.maximumNumberOfLines == 0, "Editing did not lift the cap")
        #expect(textView.isScrollEnabled, "An editor being edited does not scroll")
        let kept = await RestingCapEditorHost.holds(for: .milliseconds(400)) {
            abs(textView.frame.height - resting) < 1
        }
        #expect(kept, "Beginning to edit made the block \(textView.frame.height) pt, from its resting \(resting) pt")

        textView.selectedRange = NSRange(location: (textView.text as NSString).length, length: 0)
        textView.insertText(Self.longText)
        let stillKept = await RestingCapEditorHost.holds(for: .milliseconds(400)) {
            abs(textView.frame.height - resting) < 1
        }
        #expect(stillKept, "Typing on made the block \(textView.frame.height) pt, from its resting \(resting) pt")
        #expect(textView.resignFirstResponder(), "The hosted editor could not give up focus")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    @Test("While editing, the editor grows with its text, and stops at the editing height")
    func editingGrowsWithTheText() async throws {
        let host = try RestingCapEditorHost(text: Self.shortText, cap: Self.cap, width: Self.width)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        #expect(textView.becomeFirstResponder(), "The hosted editor could not take focus")
        let floor = await RestingCapEditorHost.settle { abs(textView.frame.height - Self.cap.minHeight) < 1 }
        #expect(floor, "A one-line block being edited is \(textView.frame.height) pt, not the 60 pt least height")

        textView.selectedRange = NSRange(location: (textView.text as NSString).length, length: 0)
        textView.insertText(" A second sentence, long enough to wrap onto a line of its own, and then onto a third "
                            + "line and a fourth, so that the block outgrows the least height.")
        let middle = RestingCapEditorHost.fittingHeight(of: textView, width: Self.width)
        #expect(middle > Self.cap.minHeight && middle < Self.cap.editingMaxHeight,
                "The fixture's middle height \(middle) pt does not sit between the two bounds")
        let followed = await RestingCapEditorHost.settle { abs(textView.frame.height - middle) < 1 }
        #expect(followed, "After typing, the editor is \(textView.frame.height) pt, not its text's \(middle) pt")

        textView.insertText(Self.longText)
        let stopped = await RestingCapEditorHost.settle { abs(textView.frame.height - Self.cap.editingMaxHeight) < 1 }
        #expect(stopped, "A long block being edited is \(textView.frame.height) pt, not the 220 pt editing height")
        #expect(textView.resignFirstResponder(), "The hosted editor could not give up focus")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    /// The formatting bar's Text Color presents the system colour picker. Opening it leaves the text view focused —
    /// measured on iPad (a popover) and iPhone (a sheet), iOS 26.5 — but typing a value into the picker's own Sliders
    /// fields takes focus, which ENDS editing while the reader is still formatting. On #1360's first build that ending
    /// collapsed a long block to its resting lines behind the picker, scrolled to the top, hiding the range being
    /// coloured. The test takes the focus away itself, as the picker's field does, so it asks the same question on
    /// either host.
    @Test("While the colour picker is up, losing focus does not close the block behind it; when the picker is done and focus has not come back, the block rests")
    func theColorPickerKeepsTheBlockOpen() async throws {
        let host = try RestingCapEditorHost(text: Self.longText, cap: Self.cap, width: Self.width)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        let resting = max(RestingCapEditorHost.fittingHeight(of: textView, width: Self.width), Self.cap.minHeight)
        let open = try await host.openMidEdit(textView, selecting: NSRange(location: 300, length: 12))
        #expect(open, "The fixture's block did not open to the 220 pt editing height")

        #expect(RestingCapEditorHost.sendFormattingAction("Text Color", of: textView), "The bar has no Text Color")
        let picker = try #require(await host.presented(UIColorPickerViewController.self),
                                  "Text Color presented no colour picker")
        if textView.isFirstResponder {
            #expect(textView.resignFirstResponder(), "The hosted editor could not give up focus to the picker")
        }
        let keptOpen = await RestingCapEditorHost.holds(for: .milliseconds(500)) { host.isOpen(textView) }
        #expect(keptOpen, """
            Behind the colour picker the block is \(textView.frame.height) pt, capped at \
            \(textView.textContainer.maximumNumberOfLines) lines and scrolled to \(textView.contentOffset.y)
            """)

        // The picker is done and focus has not come back — as when the reader closes it from its own field: the edit
        // ended with the picker, so the block rests.
        let delegate = try #require(textView.delegate as? UIColorPickerViewControllerDelegate,
                                    "The editor's coordinator is not the colour picker's delegate")
        delegate.colorPickerViewControllerDidFinish?(picker)
        let rested = await RestingCapEditorHost.settle {
            !textView.isScrollEnabled && textView.textContainer.maximumNumberOfLines == Self.cap.lines
                && textView.contentOffset.y == -textView.adjustedContentInset.top
                && abs(textView.frame.height - resting) < 1
        }
        #expect(rested, """
            After the picker, with focus elsewhere, the block is \(textView.frame.height) pt, capped at \
            \(textView.textContainer.maximumNumberOfLines) lines and scrolled to \(textView.contentOffset.y)
            """)
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    /// The formatting bar's Link presents an alert whose text field takes focus from the text view. When the reader is
    /// done with it — here Cancel, whose handler is the editor's own — the block is open exactly when focus came back
    /// to it, and stays so. Measured in this host, focus DOES come back once the alert has gone (the log line below),
    /// so the block must stay open: a sheet's end that rested it regardless would close the block being typed in.
    @Test("The link alert takes focus without closing the block behind it; after Cancel the block is open only with focus")
    func theLinkAlertKeepsTheBlockOpen() async throws {
        let host = try RestingCapEditorHost(text: Self.longText, cap: Self.cap, width: Self.width)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        let open = try await host.openMidEdit(textView, selecting: NSRange(location: 300, length: 12))
        #expect(open, "The fixture's block did not open to the 220 pt editing height")

        #expect(RestingCapEditorHost.sendFormattingAction("Link selected text to a URL", of: textView),
                "The bar has no Link")
        let alert = try #require(await host.presented(UIAlertController.self), "Link presented no alert")
        // A reader taps the alert once it is up: the hold and the Cancel come after UIKit has finished presenting it.
        #expect(await host.finishedPresenting(alert), "The link alert never finished appearing")
        let tookFocus = await RestingCapEditorHost.settle { !textView.isFirstResponder }
        #expect(tookFocus, "The link alert did not take focus, so this test exercises nothing")
        let keptOpen = await RestingCapEditorHost.holds(for: .milliseconds(500)) { host.isOpen(textView) }
        #expect(keptOpen, """
            Behind the link alert the block is \(textView.frame.height) pt, capped at \
            \(textView.textContainer.maximumNumberOfLines) lines and scrolled to \(textView.contentOffset.y)
            """)

        // Cancel, as a tap runs it: the alert goes, then the action's handler runs.
        let cancel = try #require(alert.actions.first { $0.style == .cancel }, "The link alert has no Cancel")
        let handler = try #require(RestingCapEditorHost.handler(of: cancel), "Cancel carries no handler to run")
        #expect(await host.dismissPresented(), "The link alert did not go")
        handler(cancel)
        let consistent: () -> Bool = {
            textView.isFirstResponder
                ? textView.isScrollEnabled && textView.textContainer.maximumNumberOfLines == 0
                : !textView.isScrollEnabled && textView.textContainer.maximumNumberOfLines == Self.cap.lines
        }
        // Arrive — a block without focus rests on the next turn — and then STAY: a wrong rest also comes a turn late.
        let settled = await RestingCapEditorHost.settle(until: consistent)
        let stayed = await RestingCapEditorHost.holds(for: .milliseconds(500), consistent)
        print("[RichTextRestingCapTests] after the link alert's Cancel, focus came back: \(textView.isFirstResponder)")
        #expect(settled && stayed, """
            After the link alert's Cancel the block \(textView.isFirstResponder ? "has" : "does not have") focus, but \
            is capped at \(textView.textContainer.maximumNumberOfLines) lines with scrolling \
            \(textView.isScrollEnabled ? "on" : "off")
            """)
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    @Test("A short block rests at the least height")
    func aShortBlockRestsAtTheLeastHeight() async throws {
        let host = try RestingCapEditorHost(text: Self.shortText, cap: Self.cap, width: Self.width)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        #expect(!textView.isScrollEnabled, "A resting capped editor still scrolls")
        let fitting = RestingCapEditorHost.fittingHeight(of: textView, width: Self.width)
        #expect(fitting < Self.cap.minHeight, "The fixture's short text is \(fitting) pt, not under the least height")
        let settled = await RestingCapEditorHost.settle { abs(textView.frame.height - Self.cap.minHeight) < 1 }
        #expect(settled, "A one-line block rests at \(textView.frame.height) pt, not the 60 pt least height")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    /// The branch every editor that does NOT opt in takes — the research note's body among them. A control on the
    /// unfixed code, where every editor scrolled. It is sized by its caller's frame, as before #1360 — here a fixed
    /// 333 pt, a height no capped layout of this text lands on — and its text is never drawn any differently.
    @Test("An editor with no resting cap stays a scrolling editor, sized by its caller, at rest and after an edit")
    func anEditorWithNoCapKeepsScrolling() async throws {
        let framed: CGFloat = 333
        let host = try RestingCapEditorHost(text: Self.paragraphs, cap: nil, width: Self.width, height: framed)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        #expect(textView.isScrollEnabled, "An editor with no cap stopped scrolling at rest")
        #expect(textView.textContainer.maximumNumberOfLines == 0, "An editor with no cap was capped at rest")
        #expect(textView.text == Self.paragraphs, "An editor with no cap changed its text at rest")
        let sized = await RestingCapEditorHost.settle { abs(textView.frame.height - framed) < 1 }
        #expect(sized, "An editor with no cap is \(textView.frame.height) pt, not its caller's \(framed) pt frame")
        #expect(textView.becomeFirstResponder(), "The hosted editor could not take focus")
        textView.insertText(" Typed.")
        #expect(textView.text.contains("Typed."), "The fixture could not type into the editor")
        #expect(textView.resignFirstResponder(), "The hosted editor could not give up focus")
        #expect(textView.isScrollEnabled, "An editor with no cap stopped scrolling after an edit")
        #expect(textView.textContainer.maximumNumberOfLines == 0, "An editor with no cap was capped after an edit")
        let stillSized = await RestingCapEditorHost.holds(for: .milliseconds(300)) {
            abs(textView.frame.height - framed) < 1
        }
        #expect(stillSized, "After an edit, an editor with no cap is \(textView.frame.height) pt, not \(framed) pt")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    /// The sizing the representable hands SwiftUI, called directly for the proposals no hosted layout makes on demand.
    @Test("The capped size takes the offered width, ignores the offered height, and defers to SwiftUI when no finite width is offered")
    func theCappedSizeTakesTheOfferedWidth() async throws {
        let host = try RestingCapEditorHost(text: Self.longText, cap: Self.cap, width: Self.width)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        let resting = max(RestingCapEditorHost.fittingHeight(of: textView, width: Self.width), Self.cap.minHeight)
        #expect(RichTextRestingLayout.size(for: ProposedViewSize(width: Self.width, height: nil), of: textView,
                                           cap: Self.cap, editing: false)
                == CGSize(width: Self.width, height: resting))
        // The height a parent offers is not the editor's height: a capped editor is as tall as its lines.
        #expect(RichTextRestingLayout.size(for: ProposedViewSize(width: Self.width, height: 900), of: textView,
                                           cap: Self.cap, editing: false)?.height == resting)
        #expect(RichTextRestingLayout.size(for: ProposedViewSize(width: nil, height: 300), of: textView,
                                           cap: Self.cap, editing: false) == nil,
                "An unspecified width must defer to SwiftUI rather than invent one")
        #expect(RichTextRestingLayout.size(for: ProposedViewSize(width: .infinity, height: 300), of: textView,
                                           cap: Self.cap, editing: false) == nil,
                "An unbounded width must defer to SwiftUI rather than lay the text out on one line")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    /// SwiftUI can ask for a size at a width the view is not yet laid out at — a freshly made editor has zero bounds,
    /// and a rotation offers the new width before the frame changes — so the height must be measured at the width
    /// OFFERED. Measured against a probe at that width, never against the editor's own arithmetic.
    @Test("The capped size is measured at the width offered, not the width the editor is laid out at")
    func theCappedSizeIsMeasuredAtTheOfferedWidth() async throws {
        let host = try RestingCapEditorHost(text: Self.mediumText, cap: Self.cap, width: Self.width)
        let textView = try #require(host.textView, "The hosted editor has no UITextView")
        let laidOut = await RestingCapEditorHost.settle { abs(textView.bounds.width - Self.width) < 1 }
        #expect(laidOut, "The editor is laid out \(textView.bounds.width) pt wide, not the fixture's \(Self.width)")
        let narrow: CGFloat = 250
        let atNarrow = RestingCapEditorHost.restingHeight(like: textView, width: narrow, cap: Self.cap)
        let atLaidOut = RestingCapEditorHost.restingHeight(like: textView, width: Self.width, cap: Self.cap)
        #expect(atNarrow > atLaidOut,
                "The fixture rests \(atNarrow) pt tall at \(narrow) pt and \(atLaidOut) pt at \(Self.width): no difference to see")
        #expect(RichTextRestingLayout.size(for: ProposedViewSize(width: narrow, height: nil), of: textView,
                                           cap: Self.cap, editing: false)
                == CGSize(width: narrow, height: atNarrow),
                "Offered \(narrow) pt, the editor did not measure its lines at \(narrow) pt")
        #expect(await host.close(), "The hosting controller outlived the test")
    }

    // MARK: The Mac, read from source

    /// No test target hosts the Mac, so the Mac half of ``aChangeToARestingBlockIsReportedWithItsParagraphBreaks()`` is
    /// read from the source: the Mac coordinator's `textDidChange` — where every formatting-bar action, and every typed
    /// change, arrives — reports through the one `report(_:)` that test drives, and that function puts the breaks back
    /// BEFORE its platform branch, so the Mac compiles the same restore. Before review round 2 it did not, and the Mac
    /// saved a block formatted at rest with its paragraphs run together.
    @Test("Every report, the Mac's included, puts a resting block's paragraph breaks back before it serialises")
    func everyReportPutsTheBreaksBack() throws {
        let code = try Self.editorSource()
        let report = try Self.body(of: "fileprivate func report(_ storage: NSAttributedString)", in: code)
        let restore = try #require(report.range(of: "let stored = RichTextRestingText.withBreaksRestored(storage)"),
                                   "report(_:) serialises the storage without putting its paragraph breaks back")
        let branch = try #require(report.range(of: "#if os(iOS)"), "report(_:) no longer has its platform branch")
        #expect(restore.upperBound <= branch.lowerBound,
                "report(_:) puts the breaks back inside its iOS branch, so the Mac never does")
        #expect(!report[restore.upperBound...].contains("storage"),
                "report(_:) serialises the storage itself somewhere after putting the breaks back on a copy")
        #expect(Self.calls(of: "onChange", in: code) == 1 && report.contains("onChange("),
                "Something other than report(_:) hands the editor's text to onChange")
        // Since #1447 the Mac's textDidChange reports through textChanged(_:), which an undo or a redo reaches too.
        let macChange = try Self.body(of: "private func textChanged(_ textView: NSTextView)", in: code)
        #expect(Self.calls(of: "report", in: macChange) == 1 && macChange.contains("report(storage)"),
                "The Mac's textChanged(_:) does not report through report(_:)")
    }

    /// The Mac-only resting wiring, which no hosted test reaches: a new width counts the resting lines again (the
    /// harness measured 250 pt → six lines, 420 pt → five, the ellipsis drawn at each), a rest draws the counted lines
    /// and keeps the selection the swap would move, and a recount lays the viewport out again — without which a new
    /// count kept the old truncation and drew no ellipsis.
    @Test("On the Mac a new width recounts a resting block's lines, and a rest draws the count and keeps the selection")
    func theMacRestingWiringIsInPlace() throws {
        let code = try Self.editorSource()
        let setFrame = try Self.body(of: "override func setFrameSize(_ newSize: NSSize)", in: code)
        #expect(setFrame.contains("if widthChanged { onWidthChange?() }"),
                "RichTextFocusTextView does not report a change of width")
        let make = try Self.body(of: "func makeNSView(context: Context) -> NSScrollView", in: code)
        let onWidth = try Self.body(of: "textView.onWidthChange = ", in: make)
        #expect(onWidth.contains("coordinator.widthChanged(in: scroll)"),
                "The Mac editor does not hand a change of width to its coordinator")
        // Since #1448 the recount a new width schedules is shared with a change at rest (`scheduleRecount(in:)`), so the
        // call is read through it: the width change schedules it, and the scheduled body recounts.
        let widthChanged = try Self.body(of: "fileprivate func widthChanged(in scrollView: NSScrollView)", in: code)
        let scheduled = try Self.body(of: "private func scheduleRecount(in scrollView: NSScrollView)", in: code)
        #expect(widthChanged.contains("scheduleRecount(in: scrollView)")
                    && scheduled.contains("RichTextRestingLayout.recount(scrollView, cap: restingCap)"),
                "A change of width does not recount a resting block's lines")
        let recount = try Self.body(of: "static func recount(_ scrollView: NSScrollView, cap: RichTextRestingCap)",
                                    in: code)
        #expect(recount.contains("restingLines(of: textView, width: scrollView.frame.width, cap: cap)"),
                "A recount does not count the resting lines at the new width")
        #expect(recount.contains("layout.textViewportLayoutController.layoutViewport()"),
                "A recount does not lay the viewport out again, so the old truncation stays drawn")
        let rest = try Self.body(of: "static func rest(_ scrollView: NSScrollView, cap: RichTextRestingCap)", in: code)
        #expect(rest.contains("maximumNumberOfLines = restingLines(of: textView, width: scrollView.frame.width,"),
                "A Mac rest does not draw the counted resting lines")
        let save = try #require(rest.range(of: "let selection = textView.selectedRanges"),
                                "A Mac rest does not save the selection before swapping the breaks")
        let swap = try #require(rest.range(of: "RichTextRestingText.drawBreaksAsLines(in: storage)"),
                                "A Mac rest does not draw the breaks as lines")
        let keep = try #require(rest.range(of: "textView.selectedRanges = selection"),
                                "A Mac rest does not put the selection back after swapping the breaks")
        #expect(save.upperBound <= swap.lowerBound && swap.upperBound <= keep.lowerBound,
                "A Mac rest saves or restores the selection on the wrong side of the swap")
    }

    /// #1447. On the Mac an undo or a redo edits a block's text storage and posts NO `NSTextDidChange` — measured in a
    /// harness that compiles this file, for the block with focus as well as for one without — so the coordinator's
    /// `textDidChange`, then the only way back to the entry, never heard of one: the block showed the undone text and
    /// its entry, its export and its sync kept the text from before the undo. The Mac coordinator now marks an edit its
    /// storage takes WHILE an undo or redo runs, and reports it — through the same `textChanged(_:)` a typed change
    /// takes — when the undo manager says the undo or redo is done. The harness is the runtime evidence (no test target
    /// hosts the Mac); this reads the wiring.
    @Test("On the Mac an undo or a redo that edits a block's text is reported, whether or not the block has focus")
    func theMacReportsAnUndoOrARedo() throws {
        // Every body is read with its `//` comments cut, so a commented-out line is not read as code.
        let code = try Self.editorSource()
        let follow = Self.uncommented(try Self.body(of: "fileprivate func followUndo(of textView: NSTextView)", in: code))
        #expect(follow.contains("name: NSTextStorage.didProcessEditingNotification, object: textView.textStorage"),
                "The Mac coordinator does not watch its own text storage for edits")
        #expect(follow.contains("name: .NSUndoManagerDidUndoChange, object: nil")
                    && follow.contains("name: .NSUndoManagerDidRedoChange, object: nil"),
                "The Mac coordinator does not hear when an undo or a redo is done")
        let make = Self.uncommented(try Self.body(of: "func makeNSView(context: Context) -> NSScrollView", in: code))
        #expect(make.components(separatedBy: "coordinator.followUndo(of: textView)").count - 1 == 1,
                "The Mac editor does not start following undo, once, for its text view")
        let edited = Self.uncommented(try Self.body(
            of: "@objc private func storageDidProcessEditing(_ notification: Notification)", in: code))
        #expect(edited.contains("manager.isUndoing || manager.isRedoing") && edited.contains("textChangedByUndo = true"),
                "An edit to the storage is not marked as an undo's only while an undo or redo runs")
        let done = Self.uncommented(try Self.body(
            of: "@objc private func undoManagerDidUndoOrRedo(_ notification: Notification)", in: code))
        #expect(done.contains("guard textChangedByUndo") && Self.calls(of: "textChanged", in: done) == 1,
                "A finished undo or redo does not report the block its edit reached, and only that block")
        #expect(done.contains("RichTextRestingLayout.rest(scrollView, cap: restingCap)"),
                "A block at rest is not put back at rest after an undo, which can bring back a paragraph break")
        let changed = Self.uncommented(try Self.body(of: "private func textChanged(_ textView: NSTextView)", in: code))
        #expect(Self.calls(of: "report", in: changed) == 1 && changed.contains("textChangedByUndo = false"),
                "textChanged(_:) does not report, or leaves an undo's mark to report the same text twice")
        let typed = Self.uncommented(try Self.body(of: "func textDidChange(_ notification: Notification)", in: code))
        #expect(Self.calls(of: "textChanged", in: typed) == 1 && Self.calls(of: "report", in: typed) == 0,
                "A typed change does not take the same path an undo takes")
    }

    /// #1448 (1). The Mac's formatting bar sits above every block and its buttons take no focus, so Bold can widen a
    /// RESTING block's lines; the change arrives through `textDidChange`, which never counted the resting lines again,
    /// so the cap kept the count from the last rest and could fall on a blank line with no ellipsis. A change to a block
    /// at rest now schedules the same deferred recount a change of width does. Measured in the lane's Mac harness
    /// (`work/MACCOL/harness/editor/main.swift`, macOS 27): bolding a resting block's first paragraph left 6 lines
    /// drawn where a fresh count gave 5 on `v2`, and 5 and 5 with this change.
    @Test("On the Mac a change to a resting block counts its lines again, as a change of width does (#1448)")
    func theMacRecountsARestingBlockAfterAChange() throws {
        let code = try Self.editorSource()
        let changed = Self.uncommented(try Self.body(of: "private func textChanged(_ textView: NSTextView)", in: code))
        #expect(Self.calls(of: "scheduleRecount", in: changed) == 1 && changed.contains("!isEditing"),
                "A change to a block at rest does not schedule a recount of its resting lines")
        let width = Self.uncommented(try Self.body(of: "fileprivate func widthChanged(in scrollView: NSScrollView)", in: code))
        #expect(Self.calls(of: "scheduleRecount", in: width) == 1,
                "A change of width no longer takes the recount a change at rest takes")
        let schedule = Self.uncommented(try Self.body(of: "private func scheduleRecount(in scrollView: NSScrollView)",
                                                      in: code))
        #expect(schedule.contains("Task { @MainActor") && schedule.contains("!self.isEditing")
                    && schedule.contains("RichTextRestingLayout.recount(scrollView, cap: restingCap)"),
                "The scheduled recount does not run later, at rest only")
    }

    /// #1448 (2). With legacy, always-shown scrollers a block being edited wraps at its scroll view's width LESS the
    /// scroller, but its height was measured at the whole width, so it came out a line short and scrolled by that line.
    /// Measured in the lane's Mac harness with a legacy scroller (17 pt): a block whose text needs 76 pt was sized 60 pt
    /// on `v2`. Both measurements — the size SwiftUI asks for and the height a change asks again for — now take the
    /// width the text wraps at.
    @Test("On the Mac an edited block is measured at the width its text wraps at, scroller excluded (#1448)")
    func theMacMeasuresAtTheTextWidth() throws {
        let code = try Self.editorSource()
        let changed = Self.uncommented(try Self.body(of: "private func textChanged(_ textView: NSTextView)", in: code))
        #expect(changed.contains("scrollView.contentSize.width") && !changed.contains("enclosingScrollView?.frame.width"),
                "A change measures the block's height at its frame's width, not the width its text wraps at")
        let size = Self.uncommented(try Self.body(
            of: "static func size(for proposal: ProposedViewSize, of scrollView: NSScrollView,", in: code))
        #expect(size.contains("textWidth(of: scrollView, frameWidth: width)"),
                "The size SwiftUI asks for is measured at the offered width, not the width the text wraps at")
        let textWidth = Self.uncommented(try Self.body(
            of: "static func textWidth(of scrollView: NSScrollView, frameWidth: CGFloat) -> CGFloat", in: code))
        #expect(textWidth.contains("NSScrollView.contentSize(forFrameSize:")
                    && textWidth.contains("scrollView.hasVerticalScroller")
                    && textWidth.contains("scrollerStyle: scrollView.scrollerStyle"),
                "The text width does not take the scroller the block draws, in the style it draws it")
    }

    /// #1477. A capped Mac block used to go back to rest from INSIDE `resignFirstResponder`, editing its text storage
    /// before the window had moved its first responder — which, by the issue's reading, re-arms the insertion point of
    /// a view that is about to lose focus, and left a non-blinking caret in a three-paragraph block while another held
    /// the live one. The rest now runs once focus has moved, and not at all if focus came back first. No harness could
    /// show the caret: an app launched from a shell is never active, and an inactive app draws no insertion point; the
    /// check is by eye on a Mac.
    @Test("On the Mac a block goes back to rest once focus has moved, never inside resignFirstResponder (#1477)")
    func theMacRestsAfterFocusHasMoved() throws {
        let code = try Self.editorSource()
        let focus = Self.uncommented(try Self.body(
            of: "fileprivate func focusChanged(_ focused: Bool, in scrollView: NSScrollView)", in: code))
        #expect(!focus.contains("RichTextRestingLayout.rest("),
                "A focus change still puts the block at rest synchronously, inside resignFirstResponder")
        #expect(Self.calls(of: "scheduleRest", in: focus) == 1, "Losing focus does not schedule the block's rest")
        let schedule = Self.uncommented(try Self.body(of: "private func scheduleRest(in scrollView: NSScrollView)",
                                                      in: code))
        #expect(schedule.contains("Task { @MainActor") && schedule.contains("!self.isEditing")
                    && schedule.contains("RichTextRestingLayout.rest(scrollView, cap: restingCap)"),
                "The scheduled rest does not run later, and only if focus has not come back")
    }

    /// #1449. The Mac's ⚙ Collection popover rests the collection's Note capped like the Introduction beside it, in the
    /// shared editor's plain-text mode: the note is a plain `String?` on the model, and a rich-text one would be a stored
    /// property — a CloudKit schema change. On the Mac that mode draws no formatting bar and its text view takes no
    /// formatting; the colour panel, which follows the focused editor, is never handed one.
    @Test("On the Mac a plain-text editor draws no formatting bar and its text view takes no formatting (#1449)")
    func theMacPlainTextEditorTakesNoFormatting() throws {
        let code = try Self.editorSource()
        let editor = Self.uncommented(try Self.body(of: "struct RichTextEditor: View", in: code))
        let bar = try #require(editor.range(of: "RichTextFormattingBar(controller: controller)"),
                               "The Mac editor no longer draws a formatting bar at all")
        let guardRange = try #require(editor.range(of: "if !plainText {"),
                                      "The Mac editor draws its formatting bar whatever its mode")
        #expect(guardRange.upperBound <= bar.lowerBound, "The formatting bar is not inside the plain-text guard")
        let make = Self.uncommented(try Self.body(of: "func makeNSView(context: Context) -> NSScrollView", in: code))
        #expect(make.contains("textView.isRichText = !plainText"), "A plain-text Mac editor's text view takes formatting")
        #expect(make.contains("if !plainText { controller.textView = textView }"),
                "A plain-text Mac editor hands its text view to the formatting controller, and so to the colour panel")
    }

    /// The same mode on iOS, hosted: no formatting in the edit menu and no formatting bar over the keyboard. (No iOS
    /// surface opts in today — the iOS note is a growing `TextField` — but the mode is the editor's, on both platforms.)
    @Test("A plain-text editor offers no formatting on iOS (#1449)")
    func aPlainTextEditorOffersNoFormattingOnIOS() async throws {
        let rich = try RestingCapEditorHost(text: "A note.", cap: Self.cap, width: Self.width)
        let plain = try RestingCapEditorHost(text: "A note.", cap: Self.cap, width: Self.width, plainText: true)
        let richView = try #require(rich.textView, "The rich editor drew no text view")
        let plainView = try #require(plain.textView, "The plain editor drew no text view")
        #expect(richView.allowsEditingTextAttributes && richView.inputAccessoryView != nil,
                "The control: a rich editor offers formatting in its edit menu and over the keyboard")
        #expect(!plainView.allowsEditingTextAttributes, "A plain-text editor offers formatting in its edit menu")
        #expect(plainView.inputAccessoryView == nil, "A plain-text editor draws a formatting bar over the keyboard")
        let richClosed = await rich.close()
        let plainClosed = await plain.close()
        #expect(richClosed && plainClosed, "A hosting controller outlived the test")
    }

    /// `code` with every `//` comment cut from its line, so a commented-out call is not read as one. (The bodies it is
    /// given hold no `//` inside a string literal.)
    private static func uncommented(_ code: String) -> String {
        code.components(separatedBy: "\n")
            .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line }
            .joined(separator: "\n")
    }

    /// `CollectionRichTextEditor.swift`, read from the source tree.
    private static func editorSource() throws -> String {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "FRUSExplorer/Collections/CollectionRichTextEditor.swift")
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// The braces-inclusive body `header` opens — from the first `{` after it to the `}` that closes that one. `header`
    /// must occur exactly once in `code`, so a test never reads the wrong declaration's body.
    private static func body(of header: String, in code: String) throws -> String {
        let occurrences = code.components(separatedBy: header).count - 1
        #expect(occurrences == 1, "\"\(header)\" occurs \(occurrences) times, not once")
        let start = try #require(code.range(of: header), "No \"\(header)\" in the source")
        let open = try #require(code[start.upperBound...].firstIndex(of: "{"), "\"\(header)\" opens no body")
        var depth = 0
        var cursor = open
        while cursor < code.endIndex {
            if code[cursor] == "{" { depth += 1 }
            if code[cursor] == "}" {
                depth -= 1
                if depth == 0 { return String(code[open...cursor]) }
            }
            cursor = code.index(after: cursor)
        }
        Issue.record("\"\(header)\"'s body never closes")
        return ""
    }

    /// How many times `code` calls a function named `name` — `name(` not preceded by an identifier character or a dot,
    /// so neither `onChangeOf(` nor a `.onChange(` modifier counts as an `onChange(`.
    private static func calls(of name: String, in code: String) -> Int {
        var count = 0
        var searchStart = code.startIndex
        while let range = code.range(of: name + "(", range: searchStart..<code.endIndex) {
            searchStart = range.upperBound
            if range.lowerBound > code.startIndex {
                let before = code[code.index(before: range.lowerBound)]
                if before.isLetter || before.isNumber || before == "_" || before == "." { continue }
            }
            count += 1
        }
        return count
    }
}

/// What an editor reported, in order — a reference, so a hosting closure can append to it.
@MainActor
private final class ReportedText {
    /// Each report's plain-text projection.
    var plain: [String] = []
    /// Each report's RTF.
    var rtf: [Data?] = []
}

/// Hosts one real ``RichTextEditor`` at the top of a key window in the test host's own scene, offered `width` points.
@MainActor
private final class RestingCapEditorHost {
    /// The window hosting the editor; `nil` once closed.
    private var window: UIWindow?

    /// Hosts an editor over `text`, capped by `cap` (or not, for `nil`), in a frame `width` wide and — when `height`
    /// is given — that tall, in its plain-text mode when `plainText` is set (#1449); `onReport` receives each edit's RTF
    /// and plain-text projection.
    init(text: String, cap: RichTextRestingCap?, width: CGFloat, height: CGFloat? = nil, plainText: Bool = false,
         onReport: @escaping (Data?, String) -> Void = { _, _ in }) throws {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to host the editor in")
        let editor = VStack(spacing: 0) {
            RichTextEditor(initialRTF: nil, plainFallback: text, restingCap: cap,
                           plainText: plainText) { rtf, plain in onReport(rtf, plain) }
                .frame(width: width, height: height)
            Spacer(minLength: 0)
        }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: editor)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        self.window = window
    }

    /// The editor's text view, found in the window's view tree.
    var textView: UITextView? {
        window.flatMap { Self.firstTextView(in: $0) }
    }

    private static func firstTextView(in view: UIView) -> UITextView? {
        if let textView = view as? UITextView { return textView }
        for subview in view.subviews {
            if let found = firstTextView(in: subview) { return found }
        }
        return nil
    }

    /// Begins editing `textView`, waits for it to open to ``RichTextRestingCapTests/cap``'s editing height, selects
    /// `range`, and scrolls the view down as following the caret would. Returns whether it opened.
    func openMidEdit(_ textView: UITextView, selecting range: NSRange) async throws -> Bool {
        #expect(textView.becomeFirstResponder(), "The hosted editor could not take focus")
        let open = await Self.settle { abs(textView.frame.height - RichTextRestingCapTests.cap.editingMaxHeight) < 1 }
        textView.selectedRange = range
        try? await Task.sleep(for: .milliseconds(100))
        textView.setContentOffset(CGPoint(x: 0, y: 150), animated: false)
        #expect(textView.contentOffset.y > Self.scrolledDown, "The fixture could not scroll the editor")
        return open
    }

    /// How far down an editor must still be scrolled to count as left where the edit put it, rather than put back at
    /// the top — UIKit may nudge the offset to keep a selection in view, so this is a floor, not the offset set.
    static let scrolledDown: CGFloat = 50

    /// Whether `textView` is open as an edit left it: uncapped, scrolling, still scrolled down, at the editing height.
    func isOpen(_ textView: UITextView) -> Bool {
        textView.isScrollEnabled && textView.textContainer.maximumNumberOfLines == 0
            && textView.contentOffset.y > Self.scrolledDown
            && abs(textView.frame.height - RichTextRestingCapTests.cap.editingMaxHeight) < 1
    }

    /// How long the host waits for UIKit to put up, or take down, what this window's root presents: a bound on a hang,
    /// not a pace, since each wait ends as soon as UIKit is done. Timed in this suite run alone (iPhone 18 Pro Max,
    /// iOS 27.0, on a Mac running other work), a non-animated dismissal of the link alert took 2.1 to 4.4 s to finish
    /// over 30 runs, while the keyboard went back from the alert's field to the text view and its formatting bar, and
    /// the 3 s that ``settle(timeout:until:)`` allows by default ran out first in 4 of them.
    static let presentationTimeout: Duration = .seconds(15)

    /// The view controller this window's root presents, once it is a `T` — `nil` if none appears within
    /// ``presentationTimeout``.
    func presented<T: UIViewController>(_ type: T.Type) async -> T? {
        var found: T?
        _ = await Self.settle(timeout: Self.presentationTimeout) {
            found = window?.rootViewController?.presentedViewController as? T
            return found != nil
        }
        return found
    }

    /// Whether UIKit has finished putting `controller` up — in a window and no longer being presented, as it is when
    /// a reader can tap it — within ``presentationTimeout``. Timed as above, the link alert's presentation took 0.9 to
    /// 1.4 s, and in 16 runs of 16 the link-alert test asked for the alert's dismissal before it had ended.
    func finishedPresenting(_ controller: UIViewController) async -> Bool {
        await Self.settle(timeout: Self.presentationTimeout) {
            controller.viewIfLoaded?.window != nil && !controller.isBeingPresented
        }
    }

    /// Dismisses what this window's root presents, as a tap on an alert action does before running its handler, and
    /// waits, up to ``presentationTimeout``, for it to go. Returns whether it went, and logs how long it took.
    func dismissPresented() async -> Bool {
        guard let root = window?.rootViewController, let presented = root.presentedViewController else { return false }
        let clock = ContinuousClock()
        let asked = clock.now
        root.dismiss(animated: false)
        let went = await Self.settle(timeout: Self.presentationTimeout) { root.presentedViewController == nil }
        print("[RichTextRestingCapTests] \(type(of: presented)) \(went ? "went" : "had not gone") "
              + "\(clock.now - asked) after its dismissal was asked")
        return went
    }

    /// The handler a tap on `action` runs, read off the action — UIKit offers no public way to run one — or `nil` when
    /// the action does not carry it under that name.
    static func handler(of action: UIAlertAction) -> ((UIAlertAction) -> Void)? {
        typealias Handler = @convention(block) (UIAlertAction) -> Void
        guard action.responds(to: NSSelectorFromString("handler")),
              let block = action.value(forKey: "handler") else { return nil }
        let handler = unsafeBitCast(block as AnyObject, to: Handler.self)
        return { handler($0) }
    }

    /// Sends the action of the formatting bar's item labelled `label` — the bar the editor hangs on its keyboard — as
    /// a tap would. Returns whether the bar had the item and the action was delivered.
    static func sendFormattingAction(_ label: String, of textView: UITextView) -> Bool {
        guard let item = (textView.inputAccessoryView as? UIToolbar)?.items?
                .first(where: { $0.accessibilityLabel == label }),
              let action = item.action else { return false }
        return UIApplication.shared.sendAction(action, to: item.target, from: item, for: nil)
    }

    /// The height `textView` fits its text in at `width` under its current container settings, rounded up.
    static func fittingHeight(of textView: UITextView, width: CGFloat) -> CGFloat {
        textView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height.rounded(.up)
    }

    /// The height of `textView`'s text with no cap at all — from a probe text view, never from the one under test.
    static func uncappedHeight(like textView: UITextView, width: CGFloat) -> CGFloat {
        let probe = UITextView()
        probe.font = textView.font
        probe.attributedText = textView.attributedText
        return fittingHeight(of: probe, width: width)
    }

    /// The height `textView`'s text rests at under `cap` at `width` — from a probe text view given the resting text
    /// and the resting layout, never from the one under test.
    static func restingHeight(like textView: UITextView, width: CGFloat, cap: RichTextRestingCap) -> CGFloat {
        let probe = UITextView()
        probe.font = textView.font
        probe.attributedText = textView.attributedText
        probe.isScrollEnabled = false
        probe.textContainer.maximumNumberOfLines = cap.lines
        probe.textContainer.lineBreakMode = .byTruncatingTail
        return max(fittingHeight(of: probe, width: width), cap.minHeight)
    }

    /// The lines Vision reads in `view` as drawn, top to bottom.
    static func recognizedLines(in view: UIView) throws -> [String] {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        let background = UIColor.systemBackground.resolvedColor(with: view.traitCollection)
        let image = UIGraphicsImageRenderer(bounds: view.bounds, format: format).image { context in
            background.setFill()
            context.fill(view.bounds)
            view.layer.render(in: context.cgContext)
        }
        let cgImage = try #require(image.cgImage, "The rendered text view has no bitmap")
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: cgImage).perform([request])
        return (request.results ?? [])
            .sorted { $0.boundingBox.maxY > $1.boundingBox.maxY }
            .compactMap { $0.topCandidates(1).first?.string }
    }

    /// Pumps the main run loop until `condition` holds or `timeout` passes, and reports whether it held.
    static func settle(timeout: Duration = .seconds(3), until condition: () -> Bool) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while clock.now < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }

    /// Pumps the main run loop for `duration`, and reports whether `condition` held at every look — for a state that
    /// must not merely arrive but stay.
    static func holds(for duration: Duration, _ condition: () -> Bool) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: duration)
        while clock.now < deadline {
            if !condition() { return false }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }

    /// Takes the window down — dismissing anything its root presents — and waits for the hosting controller to
    /// deallocate. Returns whether it went.
    func close() async -> Bool {
        weak let controller = window?.rootViewController
        if let presenter = window?.rootViewController, presenter.presentedViewController != nil {
            presenter.dismiss(animated: false)
        }
        window?.endEditing(true)
        window?.isHidden = true
        window?.rootViewController = nil
        window = nil
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(2))
        while controller != nil, clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(10))
        }
        return controller == nil
    }
}
#endif

// MARK: - CollectionProseAppearanceTests

/// Text typed in a prose block carries the editor's dynamic text colour, and `CollectionProse` read a colour under the
/// current appearance, so a collection exported while that was dark tagged typed prose white: `color:#FFFFFF` in HTML,
/// `w:color FFFFFF` in Word, white text in a PDF, and white on the live preview's always-light page. These read each
/// editor's own RTF while the current appearance is dark, as it is for an export whenever the thread it runs on was
/// last left with a dark one.
///
/// The Mac's `NSTextView` writes typed text's `NSColor.textColor` as `\cname textColor` over black, under either
/// appearance. iOS's `UITextView` writes its `UIColor.label` as `\cname labelColor` over the colour the appearance it
/// was written under draws, white in dark mode. UIKit reads `labelColor` back as the dynamic colour, and `textColor`,
/// a name it does not know, as its colour table's black: in this target, which runs on iOS, iOS's own typed text is
/// the case that fails on the code before the fix.
///
/// Version history:
///   1.0 — Session 2026-10-24 (FRUS Explorer Light, S15d's follow-up): initial implementation
@Suite("Collection prose reads a colour as the light appearance draws it, whatever the appearance at export")
struct CollectionProseAppearanceTests {

    /// Text typed in the Mac's editor, byte for byte as AppKit writes it under either appearance: the editor's
    /// `NSTextView` (13-point system font) gives typed text `NSColor.textColor`, by name.
    static let typedOnMac = #"""
        {\rtf1\ansi\ansicpg1252\cocoartf2907
        \cocoatextscaling0\cocoaplatform0{\fonttbl\f0\fnil\fcharset0 HelveticaNeue;}
        {\colortbl;\red255\green255\blue255;\red0\green0\blue0;}
        {\*\expandedcolortbl;;\cssrgb\c0\c0\c0\cname textColor;}
        \pard\tx560\tx1120\tx1680\tx2240\tx2800\tx3360\tx3920\tx4480\tx5040\tx5600\tx6160\tx6720\pardirnatural\partightenfactor0

        \f0\fs26 \cf2 Typed on a Mac.}
        """#

    /// Text typed in iOS's editor in dark mode, byte for byte as the editor stores it (its fonts at the 13-point
    /// storage size): the `UITextView` gives typed text `UIColor.label`, by name, over the white dark mode draws.
    static let typedOnIOSInDark = #"""
        {\rtf1\ansi\ansicpg1252\cocoartf2907
        \cocoatextscaling1\cocoaplatform1{\fonttbl\f0\fnil\fcharset0 .SFUI-Regular;}
        {\colortbl;\red255\green255\blue255;\red255\green255\blue255;}
        {\*\expandedcolortbl;;\csgray\c100000\cname labelColor;}
        \pard\tx560\tx1120\tx1680\tx2240\tx2800\tx3360\tx3920\tx4480\tx5040\tx5600\tx6160\tx6720\pardirnatural\partightenfactor0

        \f0\fs26 \cf2 Typed on an iPhone in dark mode.}
        """#

    /// A fixed sRGB colour, as the Mac writes one.
    static let fixedRed = #"""
        {\rtf1\ansi\ansicpg1252\cocoartf2907
        \cocoatextscaling0\cocoaplatform0{\fonttbl\f0\fswiss\fcharset0 Helvetica;}
        {\colortbl;\red255\green255\blue255;\red190\green0\blue21;}
        {\*\expandedcolortbl;;\cssrgb\c80000\c10000\c10000;}
        \pard\tx560\tx1120\tx1680\tx2240\tx2800\tx3360\tx3920\tx4480\tx5040\tx5600\tx6160\tx6720\pardirnatural\partightenfactor0

        \f0\fs24 \cf2 A fixed red.}
        """#

    /// A system colour, which RTF also stores by name, as the Mac writes `NSColor.systemRed`.
    static let systemRed = #"""
        {\rtf1\ansi\ansicpg1252\cocoartf2907
        \cocoatextscaling0\cocoaplatform0{\fonttbl\f0\fswiss\fcharset0 Helvetica;}
        {\colortbl;\red255\green255\blue255;\red252\green33\blue37;}
        {\*\expandedcolortbl;;\cssrgb\c100000\c23137\c18824\cname systemRedColor;}
        \pard\tx560\tx1120\tx1680\tx2240\tx2800\tx3360\tx3920\tx4480\tx5040\tx5600\tx6160\tx6720\pardirnatural\partightenfactor0

        \f0\fs24 \cf2 The system red.}
        """#

    /// Runs `body` while the current appearance is dark, or light: what a dynamic colour resolves with.
    static func under<T>(dark: Bool, _ body: () -> T) throws -> T {
        var result: T?
        #if canImport(UIKit)
        UITraitCollection(userInterfaceStyle: dark ? .dark : .light).performAsCurrent { result = body() }
        #elseif canImport(AppKit)
        NSAppearance(named: dark ? .darkAqua : .aqua)?.performAsCurrentDrawingAppearance { result = body() }
        #endif
        return try #require(result)
    }

    /// The sRGB components of a run's colour under the current appearance, read as the code before the fix read them.
    static func components(_ color: Any) -> [CGFloat] {
        #if canImport(UIKit)
        guard let color = color as? UIColor else { return [] }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return [r, g, b]
        #elseif canImport(AppKit)
        guard let color = (color as? NSColor)?.usingColorSpace(.sRGB) else { return [] }
        return [color.redComponent, color.greenComponent, color.blueComponent]
        #endif
    }

    /// The foreground colour of `rtf`'s first character, as the platform's RTF reader gives it.
    static func storedColour(_ rtf: String) throws -> Any {
        try #require(ProseRichText.decodedRTF(Data(rtf.utf8))?.attribute(.foregroundColor, at: 0, effectiveRange: nil))
    }

    /// The first span's `colorHex` of `rtf`, read while the current appearance is dark or light.
    static func exportedHex(_ rtf: String, dark: Bool) throws -> String? {
        try under(dark: dark) { CollectionProse.paragraphs(fromRTF: Data(rtf.utf8)) }.first?.first?.colorHex
    }

    @Test("Typed prose from either editor has no colour when the export runs under the dark appearance")
    func typedProseHasNoColourUnderDark() throws {
        // The premise, so the check below cannot pass, or fail, for want of it: this platform's own editor writes a
        // dynamic colour, which the dark appearance draws white and the light one black.
        #if canImport(UIKit)
        let own = try Self.storedColour(Self.typedOnIOSInDark)
        #elseif canImport(AppKit)
        let own = try Self.storedColour(Self.typedOnMac)
        #endif
        let drawnDark = try Self.under(dark: true) { Self.components(own) }
        let drawnLight = try Self.under(dark: false) { Self.components(own) }
        #expect(drawnDark.count == 3 && drawnDark.allSatisfy { $0 > 0.99 }, "the dark appearance draws it \(drawnDark)")
        #expect(drawnLight.count == 3 && drawnLight.allSatisfy { $0 < 0.01 }, "the light appearance draws it \(drawnLight)")

        for (editor, rtf) in [("a Mac", Self.typedOnMac), ("an iPhone", Self.typedOnIOSInDark)] {
            let paragraphs = try Self.under(dark: true) { CollectionProse.paragraphs(fromRTF: Data(rtf.utf8)) }
            try #require(paragraphs.count == 1, "text typed on \(editor)")
            #expect(paragraphs[0].map(\.colorHex) == [nil], "text typed on \(editor) carries no colour into an export")
        }
    }

    @Test("A chosen colour exports as the light appearance draws it, under either appearance")
    func chosenColourIsTheLightAppearances() throws {
        // A fixed colour is its own value under either appearance. (Each value is read before its check, so a
        // failure prints it: Swift Testing does not expand an expression that throws.)
        let fixedDark = try Self.exportedHex(Self.fixedRed, dark: true)
        let fixedLight = try Self.exportedHex(Self.fixedRed, dark: false)
        #expect(fixedDark == "CC1919")
        #expect(fixedLight == "CC1919")

        // A system colour is its light shade under either. The premise: the two appearances draw it differently.
        let system = try Self.storedColour(Self.systemRed)
        let darkShade = try Self.under(dark: true) { Self.components(system) }
        let lightShade = try Self.under(dark: false) { Self.components(system) }
        try #require(lightShade.count == 3)
        #expect(darkShade != lightShade, "the appearances draw the system colour alike: \(darkShade)")
        // As CollectionProse formats a colour.
        let lightHex = String(format: "%02X%02X%02X", Int(lightShade[0] * 255), Int(lightShade[1] * 255),
                              Int(lightShade[2] * 255))
        let systemDark = try Self.exportedHex(Self.systemRed, dark: true)
        let systemLight = try Self.exportedHex(Self.systemRed, dark: false)
        #expect(systemDark == lightHex)
        #expect(systemLight == lightHex)
    }

    @Test("The HTML export prints typed prose with no colour when it runs under the dark appearance")
    func htmlExportPrintsTypedProseWithNoColour() throws {
        let metadata = CollectionExportMetadata(name: "Typed Prose", note: nil)
        // The resolver decodes a block when it builds the item, so the items are built under the dark appearance too.
        let html = try Self.under(dark: true) {
            let items: [CollectionExportItem] = [.prose(CollectionProse.paragraphs(fromRTF: Data(Self.typedOnMac.utf8))),
                                                 .prose(CollectionProse.paragraphs(fromRTF: Data(Self.typedOnIOSInDark.utf8)))]
            return CollectionItemHTMLRenderer(options: CollectionExportOptions()).pageHTML(metadata: metadata, items: items)
        }
        // Before the fix the iPhone's paragraph read <p><span style="color:#FFFFFF">…</span></p>.
        #expect(html.contains("<p>Typed on a Mac.</p>"))
        #expect(html.contains("<p>Typed on an iPhone in dark mode.</p>"))
    }
}

// MARK: - CollectionProseOutsideSRGBTests

/// A prose colour outside sRGB exports as six hex digits, its nearest sRGB colour, on iOS as on the Mac.
///
/// UIKit writes a Display P3 colour into a prose block's RTF in extended sRGB, with components above 1 and below 0, and
/// reads it back so. `CollectionProse` formatted each component with `%02X` and did not clamp it, so a Display P3 red
/// exported as `116FFFFFFC7FFFFFFDA`: a `color:#…` no browser draws, and a Word `w:val` that is not six hex digits
/// (`ST_HexColor`), so Word may call the file damaged. The PDF exporter, which reads six digits or none, drew the text in
/// the default colour. The Mac's `usingColorSpace(.sRGB)` clamps, and writes `FF0000` for the same bytes.
///
/// Version history:
///   1.0 — Session 2026-10-25: initial implementation, with the clamp in `CollectionProse.hex(r:g:b:)`
@Suite("A prose colour outside sRGB exports as six hex digits, as the Mac writes it")
struct CollectionProseOutsideSRGBTests {

    /// The word "Reddish" in a Display P3 red, byte for byte as iOS's editor stored it: typed into a note block, selected,
    /// and given `FF0000` in the colour picker's Sliders hex field, which the picker labels "Display P3 Hex Color #".
    /// Measured on iPhone 17, iOS 27.0, and the same on iPhone Air, iOS 26.5, but for `\cocoartf2870`. The editor's
    /// `applyColor` received extended sRGB (1.093079, −0.226852, −0.150085), which RTF keeps as `\cssrgb`.
    static let displayP3Red = #"""
        {\rtf1\ansi\ansicpg1252\cocoartf2907
        \cocoatextscaling1\cocoaplatform1{\fonttbl\f0\fnil\fcharset0 .SFUI-Regular;}
        {\colortbl;\red255\green255\blue255;\red255\green0\blue0;}
        {\*\expandedcolortbl;;\cssrgb\c109308\c-22685\c-15009;}
        \pard\tx560\tx1120\tx1680\tx2240\tx2800\tx3360\tx3920\tx4480\tx5040\tx5600\tx6160\tx6720\pardirnatural\partightenfactor0

        \f0\fs26 \cf2 Reddish}
        """#

    @Test("A Display P3 red exports as FF0000 under either appearance")
    func displayP3RedIsClamped() throws {
        #if canImport(UIKit)
        // The premise, so the checks below cannot pass for want of it: UIKit reads the colour outside 0…1.
        let stored = try CollectionProseAppearanceTests.storedColour(Self.displayP3Red)
        let read = try CollectionProseAppearanceTests.under(dark: false) { CollectionProseAppearanceTests.components(stored) }
        #expect(read.count == 3 && read[0] > 1 && read[1] < 0 && read[2] < 0, "UIKit reads the red as \(read)")
        #endif
        // Before the fix both were 116FFFFFFC7FFFFFFDA on iOS.
        let dark = try CollectionProseAppearanceTests.exportedHex(Self.displayP3Red, dark: true)
        let light = try CollectionProseAppearanceTests.exportedHex(Self.displayP3Red, dark: false)
        #expect(dark == "FF0000")
        #expect(light == "FF0000")
    }

    @Test("HTML and Word print the Display P3 red as FF0000")
    @MainActor
    func exportsPrintSixDigits() async throws {
        // A name of its own: the tests run in parallel, and each export writes a file named after its collection.
        let metadata = CollectionExportMetadata(name: "Outside sRGB \(UUID().uuidString)", note: nil)
        // The resolver decodes a block when it builds the item, so the item carries the spans it decodes to.
        let items: [CollectionExportItem] = [.prose(CollectionProse.paragraphs(fromRTF: Data(Self.displayP3Red.utf8)))]
        let html = CollectionItemHTMLRenderer(options: CollectionExportOptions()).pageHTML(metadata: metadata, items: items)
        #expect(html.contains("<p><span style=\"color:#FF0000\">Reddish</span></p>"))
        let docx = try await DocxCollectionExporter().export(metadata: metadata, items: items)
        defer { try? FileManager.default.removeItem(at: docx) }
        // The package is written stored, so word/document.xml reads in its bytes.
        let package = String(decoding: try Data(contentsOf: docx), as: UTF8.self)
        #expect(package.contains(
            "<w:rPr><w:color w:val=\"FF0000\"/></w:rPr><w:t xml:space=\"preserve\">Reddish</w:t>"))
    }
}

// MARK: - The preview's stored rows (#1765)

/// The collection preview re-resolves when a row it draws but no entry holds is stored — a summary, a
/// highlight, a note, a tag assignment — and not when a row of another document is (#1765). The
/// observer's live `@Query` is SwiftUI's; what it hands on is these values' rules, tested here. The
/// Mac's Collections window kept *No stored summary for this document* beside an inspector that listed
/// the summary, because the page's fingerprint read none of these rows.
@Suite("The collection preview follows the stored rows it draws (#1765)")
struct CollectionPreviewUserDataTests {

    private typealias Scope = CollectionPreviewUserDataScope

    private static let telegram = Scope.Document(volumeId: "frus1946v06", documentId: "d475")

    /// The digest of `scope` over the rows given, the rest empty.
    private func digest(_ scope: Scope, summaries: [GeneratedSummary] = [],
                        highlights: [DocumentHighlight] = [], notes: [ResearchNote] = [],
                        assignments: [DocumentTagAssignment] = [], tags: [UserTag] = []) -> Int {
        scope.digest(summaries: summaries, highlights: highlights, notes: notes,
                     assignments: assignments, tags: tags)
    }

    @Test("A static collection's scope is its document entries and the notes its entries name")
    func scopeFromEntries() {
        let chosen = UUID(), linked = UUID()
        let document = CollectionEntry(collectionId: UUID(), documentId: "d475", volumeId: "frus1946v06",
                                       sortOrder: 0, researchNoteId: linked, selectedNoteIds: [chosen])
        let heading = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 1)
        heading.entryKind = .heading
        let scope = Scope(entries: [document, heading])
        #expect(scope.documents == [Self.telegram])
        #expect(scope.noteIds == [chosen, linked])
        #expect(scope.volumeIds == ["frus1946v06"])
        #expect(scope.documentIds == ["d475"])
    }

    @Test("A smart collection's scope is every document its search returned")
    func scopeFromRefs() {
        let refs = [SmartCollectionDocumentRef(documentId: "d475", volumeId: "frus1946v06", sortOrder: 0),
                    SmartCollectionDocumentRef(documentId: "d1", volumeId: "frus1950v01", sortOrder: 1)]
        let scope = Scope(refs: refs)
        #expect(scope.documents == [Self.telegram, .init(volumeId: "frus1950v01", documentId: "d1")])
        #expect(scope.noteIds.isEmpty)
    }

    /// The issue's case: a summary made in the reader for a document the page shows.
    @Test("A summary stored or edited for one of the page's documents moves the digest; one for the same number in another volume does not")
    func summaryMovesTheDigest() {
        let scope = Scope(documents: [Self.telegram], noteIds: [])
        let empty = digest(scope)
        let elsewhere = GeneratedSummary(documentId: "d475", volumeId: "frus1946v07",
                                         promptId: UUID(), responseText: "Another volume's d475.")
        #expect(digest(scope, summaries: [elsewhere]) == empty)

        let summary = GeneratedSummary(documentId: "d475", volumeId: "frus1946v06",
                                       promptId: UUID(), responseText: "Kennan's analysis.")
        let stored = digest(scope, summaries: [elsewhere, summary])
        #expect(stored != empty)
        #expect(digest(scope, summaries: [summary, elsewhere]) == stored, "the order rows arrive in moved it")

        summary.responseText = "Kennan's analysis, edited."
        #expect(digest(scope, summaries: [elsewhere, summary]) != stored)
    }

    @Test("A highlight's colour and a tag assignment move the digest")
    func highlightsAndTagsMoveTheDigest() {
        let scope = Scope(documents: [Self.telegram], noteIds: [])
        let highlight = DocumentHighlight(volumeId: "frus1946v06", documentId: "d475",
                                          startOffset: 10, endOffset: 40, renderingVersion: "v1")
        let yellow = digest(scope, highlights: [highlight])
        #expect(yellow != digest(scope))
        highlight.colorTag = "green"
        #expect(digest(scope, highlights: [highlight]) != yellow)

        let tag = UserTag(name: "Containment")
        let untagged = digest(scope, tags: [tag])
        let assignment = DocumentTagAssignment(volumeId: "frus1946v06", documentId: "d475", tagId: tag.id)
        #expect(digest(scope, assignments: [assignment], tags: [tag]) != untagged)
        let elsewhere = DocumentTagAssignment(volumeId: "frus1946v07", documentId: "d475", tagId: tag.id)
        #expect(digest(scope, assignments: [elsewhere], tags: [tag]) == untagged)
    }

    @Test("A note counts when it is on one of the page's documents or an entry names it, and its edits move the digest")
    func notesMoveTheDigest() {
        let elsewhere = ResearchNote(documentId: "d9", volumeId: "frus1950v01", bodyText: "Unrelated.")
        let named = ResearchNote(documentId: "d1", volumeId: "frus1950v01", bodyText: "Named by an entry.")
        let scope = Scope(documents: [Self.telegram], noteIds: [named.id])
        #expect(digest(scope, notes: [elsewhere]) == digest(scope))

        let onTheDocument = ResearchNote(documentId: "d475", volumeId: "frus1946v06", bodyText: "Long.")
        let withNote = digest(scope, notes: [onTheDocument])
        #expect(withNote != digest(scope))
        #expect(digest(scope, notes: [named]) != digest(scope))

        onTheDocument.bodyText = "Long, and edited."
        #expect(digest(scope, notes: [onTheDocument]) != withNote)
    }

    /// A new scope's first report is a baseline, since the resolve that moved the scope read the rows;
    /// only a change within one scope re-resolves the page.
    @Test("The watch re-resolves on a change within a scope, never on a new scope's first report")
    func watchTellsAChangeFromABaseline() {
        let first = Scope(documents: [Self.telegram], noteIds: [])
        let second = Scope(documents: [Self.telegram, .init(volumeId: "frus1946v06", documentId: "d474")],
                           noteIds: [])
        var watch = CollectionPreviewUserDataWatch()
        let reports = [watch.record(1, over: first), watch.record(1, over: first),
                       watch.record(2, over: first), watch.record(3, over: second),
                       watch.record(4, over: second), watch.record(4, over: .empty)]
        // The first report is a baseline; an unchanged digest is no change; a summary stored for the
        // page's document is one; a new scope's first report is a baseline, and so is an emptied one's.
        #expect(reports == [false, false, true, false, true, false])
    }
}

// MARK: - Renaming and deleting a collection (#1823)

/// Both Collections managers rename, duplicate and delete a collection, and every delete asks first (#1823).
///
/// The Mac window's one delete was Manage Collections' `.onDelete`, which on macOS 27.2 is a trackpad swipe and
/// VoiceOver's Delete only, and asked nothing; the iPhone and iPad list deleted on a full swipe, also without asking, and
/// renamed only inside the editor. The model half is driven here; the views' wiring is read from source, since the
/// unit target cannot present a dialog.
@Suite("A collection is renamed, duplicated and deleted from either manager, and a delete asks first (#1823)",
       .serialized)
@MainActor
struct CollectionDeletionTests {

    /// A collection holding a document with an edited headnote draft, a heading, a note block and a document whose
    /// headnote is the document's own summary, with a note and a highlight on its document; and a second collection
    /// that names the same document.
    private struct Fixture {
        let context: ModelContext
        let collection: Collection
        let other: Collection
        let draft: GeneratedSummary
        let realSummary: GeneratedSummary
        let note: ResearchNote
        let highlight: DocumentHighlight
    }

    private func makeFixture(in container: ModelContainer) throws -> Fixture {
        let context = ModelContext(container)
        let collection = Collection(name: "Cold War Readers")
        let other = Collection(name: "Containment")
        context.insert(collection)
        context.insert(other)

        let draft = GeneratedSummary(documentId: "d475", volumeId: "frus1946v06", promptId: UUID(),
                                     responseText: "Kennan's case, in brief.", authorship: .userWritten,
                                     isHeadnoteDraft: true)
        let realSummary = GeneratedSummary(documentId: "d476", volumeId: "frus1946v06", promptId: UUID(),
                                           responseText: "The document's own summary.")
        context.insert(draft)
        context.insert(realSummary)

        func entry(_ documentId: String, _ order: Int, in owner: Collection) -> CollectionEntry {
            let e = CollectionEntry(collectionId: owner.id, documentId: documentId, volumeId: "frus1946v06",
                                    sortOrder: order)
            e.collection = owner
            context.insert(e)
            return e
        }
        entry("d475", 0, in: collection).headnoteSummaryId = draft.id
        let heading = entry("", 1, in: collection)
        heading.entryKind = .heading
        heading.text = "The Long Telegram"
        let prose = entry("", 2, in: collection)
        prose.entryKind = .prose
        prose.text = "The reader's own paragraph."
        entry("d476", 3, in: collection).headnoteSummaryId = realSummary.id
        _ = entry("d475", 0, in: other)

        let note = ResearchNote(documentId: "d475", volumeId: "frus1946v06", bodyText: "Read against NSC 68.")
        let highlight = DocumentHighlight(volumeId: "frus1946v06", documentId: "d475",
                                          startOffset: 10, endOffset: 40, renderingVersion: "v1")
        context.insert(note)
        context.insert(highlight)
        try context.save()
        return Fixture(context: context, collection: collection, other: other, draft: draft,
                       realSummary: realSummary, note: note, highlight: highlight)
    }

    @Test("A delete takes the collection's entries and headnote draft, and leaves the rest of the reader's work")
    func deleteTakesTheCollectionsOwnRowsOnly() throws {
        let container = try ModelContainer.makeTestContainer()
        let f = try makeFixture(in: container)
        let deletedId = f.collection.id

        CollectionDeletion.delete([f.collection], in: f.context)

        let reader = ModelContext(container)
        let collections = try reader.fetch(FetchDescriptor<Collection>())
        #expect(collections.map(\.name) == ["Containment"], "the other collection went too, or this one stayed")
        let entries = try reader.fetch(FetchDescriptor<CollectionEntry>())
        #expect(!entries.contains { $0.collectionId == deletedId },
                "the collection's entries stayed behind, pointing at no collection (the relationship is .nullify)")
        #expect(entries.count == 1, "the other collection's entry went too")
        let summaries = try reader.fetch(FetchDescriptor<GeneratedSummary>()).map(\.id)
        #expect(!summaries.contains(f.draft.id), "the collection's headnote draft stayed")
        #expect(summaries.contains(f.realSummary.id), "the document's own summary went with the collection")
        #expect(try reader.fetch(FetchDescriptor<ResearchNote>()).map(\.id) == [f.note.id], "a note went")
        #expect(try reader.fetch(FetchDescriptor<DocumentHighlight>()).map(\.id) == [f.highlight.id], "a highlight went")
    }

    @Test("Deleting several collections at once takes each one's entries")
    func deleteTakesSeveral() throws {
        let container = try ModelContainer.makeTestContainer()
        let f = try makeFixture(in: container)

        CollectionDeletion.delete([f.collection, f.other], in: f.context)

        let reader = ModelContext(container)
        #expect(try reader.fetch(FetchDescriptor<Collection>()).isEmpty)
        #expect(try reader.fetch(FetchDescriptor<CollectionEntry>()).isEmpty)
    }

    @Test("The dialog names one collection, counts several, and says what goes and what stays")
    func dialogWording() {
        let named = Collection(name: "  Cold War Readers ")
        let untitled = Collection(name: "")
        #expect(CollectionDeletion.title(for: [named]) == "Delete “Cold War Readers”?")
        #expect(CollectionDeletion.title(for: [untitled]) == "Delete “Untitled Collection”?")
        #expect(CollectionDeletion.title(for: [named, untitled, Collection(name: "Third")],
                                         locale: Locale(identifier: "en_US")) == "Delete 3 collections?")
        #expect(CollectionDeletion.title(for: []) == "Delete Collection?")

        let one = CollectionDeletion.message(count: 1)
        let many = CollectionDeletion.message(count: 2)
        #expect(one != many)
        for message in [one, many] {
            #expect(message.contains("note blocks") && message.contains("other devices"),
                    "the message no longer says the reader's writing goes, on every device: \(message)")
            #expect(message.contains("notes and highlights"), "the message no longer says what stays: \(message)")
        }
    }

    @Test("Rename trims the name, and an empty name keeps the old one")
    func renameRule() {
        let collection = Collection(name: "Cold War Readers")
        #expect(!CollectionEditorCommit.rename("   ", to: collection))
        #expect(collection.name == "Cold War Readers")
        #expect(!CollectionEditorCommit.rename(" Cold War Readers ", to: collection), "a padded copy of the name wrote")
        #expect(CollectionEditorCommit.rename("  Containment ", to: collection))
        #expect(collection.name == "Containment")
    }

    @Test("A duplicate is its own collection, and deleting it leaves the original whole")
    func duplicateThenDelete() throws {
        let container = try ModelContainer.makeTestContainer()
        let f = try makeFixture(in: container)
        let copy = f.collection.duplicate(in: f.context)
        try f.context.save()

        CollectionDeletion.delete([copy], in: f.context)

        let reader = ModelContext(container)
        let original = try #require(try reader.fetch(FetchDescriptor<Collection>()).first { $0.id == f.collection.id })
        #expect((original.documentEntries ?? []).count == 4, "deleting the copy took the original's entries")
        #expect(try reader.fetch(FetchDescriptor<GeneratedSummary>()).contains { $0.id == f.draft.id },
                "deleting the copy took the original's headnote draft")
    }

    // MARK: The views' wiring, read from source

    private static func source(_ path: String) throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent(path), encoding: .utf8)
    }

    /// The text of the declaration that `header` opens in `source`.
    private static func block(_ header: String, in source: String) throws -> String {
        let start = try #require(source.range(of: header), "no «\(header)» — re-derive this test")
        let block = try #require(WindowTargetingTests.balancedBlock(in: source, from: start.lowerBound))
        return String(source[block.startIndex..<block.endIndex])
    }

    @Test("No Collections manager deletes a collection except through the confirmation")
    func everyDeleteAsks() throws {
        for path in ["FRUSExplorer/Collections/CollectionListView.swift",
                     "FRUSExplorer/Collections/MacCollectionManagerView.swift"] {
            let text = try Self.source(path)
            let lines = text.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            // A bare delete of a collection, which no dialog asked about, is what both lists did before #1823.
            #expect(!lines.contains { $0.contains("modelContext.delete(c)") || $0.contains("deleteWithChildren(") },
                    "\(path) deletes a collection without CollectionDeletion")
            let deletes = lines.filter { $0.contains("CollectionDeletion.delete(") }.count
            let asks = lines.filter { $0.contains(".collectionDeleteConfirmation(") }.count
            #expect(deletes >= 1 && asks >= deletes,
                    "\(path) deletes \(deletes) way(s) and asks \(asks): every delete hangs from a confirmation")
        }
    }

    @Test("The iPhone and iPad list's swipe asks, and its menu renames and deletes")
    func iOSListWiring() throws {
        let list = try Self.source("FRUSExplorer/Collections/CollectionListView.swift")
        let row = try Self.block("private func row(_ collection: Collection) -> some View {", in: list)
        #expect(!list.contains(".onDelete"), "the list deletes on a swipe again, with no dialog")
        #expect(row.contains(".swipeActions(edge: .trailing, allowsFullSwipe: false)"),
                "a full swipe deletes without the reader tapping Delete")
        // Since L35 the menu's items are a builder of their own, which the row's VoiceOver actions take too (#2006).
        #expect(row.contains(".contextMenu { rowActions(for: collection, forVoiceOver: false) }"), "the row has no menu")
        let menu = try Self.block("private func rowActions(for collection: Collection, forVoiceOver: Bool) -> some View {",
                                  in: list)
        #expect(menu.contains("\"common.rename\"") && menu.contains("renaming = collection"), "the menu has no Rename")
        #expect(menu.contains("Button(role: .destructive)") && menu.contains("pendingDeletionId = collection.id"),
                "the menu has no Delete, or its Delete does not ask")
        #expect(list.contains(".collectionRenameAlert($renaming, name: $renameText)"))
        let bulk = try Self.block("private var bulkDeleteButton: some View {", in: list)
        #expect(bulk.contains(".collectionDeleteConfirmation(isPresented: $isConfirmingBulkDeletion"),
                "Edit's Delete does not ask, or its dialog does not hang from it")
    }

    @Test("The Mac's Manage Collections rows delete by right-click, and the swipe asks")
    func macManageSheetWiring() throws {
        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        let sheet = try Self.block("private struct MacManageCollectionsSheet: View {", in: mac)
        let onDelete = try Self.block(".onDelete { offsets in", in: sheet)
        #expect(onDelete.contains("deleting = offsets.map") && !onDelete.contains("CollectionDeletion.delete"),
                "the swipe deletes without asking")
        let row = try Self.block("private struct ManageCollectionRow: View {", in: mac)
        // Since L35 the menu's items are a builder of their own, which the row's VoiceOver actions take too (#2006).
        #expect(row.contains(".contextMenu { rowActions(forVoiceOver: false) }"), "the row has no right-click menu")
        let menu = try Self.block("private func rowActions(forVoiceOver: Bool) -> some View {", in: row)
        #expect(menu.contains("Button(role: .destructive, action: onDelete)"), "the right-click menu has no Delete")
        #expect(menu.contains("\"common.rename\""), "the right-click menu has no Rename")
        #expect(!row.contains("$collection.name"), "the rename field writes the name untrimmed again")
        #expect(row.contains("CollectionEditorCommit.name(newValue, to: collection)"))
    }

    @Test("The Collection menu renames, duplicates and deletes the shown collection, and Delete has no ⌘⌫")
    func macCollectionMenuWiring() throws {
        let app = try Self.source("FRUSExplorer/App/FRUSExplorerApp.swift")
        let menu = try Self.block("struct CollectionMenuContent: View {", in: app)
        for (key, call) in [("menu.collection.manage", "manager?.manageCollections()"),
                            ("menu.collection.rename", "manager?.renameCollection()"),
                            ("menu.collection.duplicate", "manager?.duplicateCollection()"),
                            ("menu.collection.delete", "manager?.deleteCollection()")] {
            let start = try #require(menu.range(of: "\"\(key)\""), "the Collection menu has no «\(key)»")
            let rest = menu[start.upperBound...]
            let next = rest.range(of: "Button(")?.lowerBound ?? rest.endIndex
            let item = rest[..<next]
            #expect(item.contains(call), "«\(key)» does not call \(call)")
            #expect(!item.contains(".keyboardShortcut"),
                    "«\(key)» has a key equivalent; ⌘⌫ belongs to the outline's text fields")
        }
        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        #expect(mac.contains(".focusedSceneValue(\\.collectionManagerCommands, managerCommands"))
        let commands = try Self.block("private var managerCommands: CollectionManagerCommandActions {", in: mac)
        #expect(commands.contains("pendingDeletion = [c]") && !commands.contains("CollectionDeletion.delete"),
                "the menu's Delete deletes without asking")
    }
}

// MARK: - CollectionEntryDeletionTests (L19, #1919, MAC-2)

/// A collection row that holds the reader's own writing or choices asks before it is deleted, on every route a row is
/// deleted by, and every other row goes at once (L19, #1919, MAC-2).
///
/// Before L19 a Mac row's red trash and iOS's full swipe deleted any row at once: a note block's text, a heading's
/// section defaults, a document's headnote draft, with no undo and on every synced device. The rule is driven here over
/// the model; the editors' wiring is read from source, since the unit target cannot present a dialog, and the dialog
/// itself is `CollectionRowDeleteTests`' (UI).
@Suite("A collection row that holds the reader's work asks before it is deleted (L19, MAC-2)", .serialized)
@MainActor
struct CollectionEntryDeletionTests {

    private func entry(_ kind: CollectionEntryKind, in context: ModelContext,
                       documentId: String = "") -> CollectionEntry {
        let e = CollectionEntry(collectionId: UUID(), documentId: documentId, volumeId: "frus1946v06", sortOrder: 0)
        e.entryKind = kind
        context.insert(e)
        return e
    }

    @Test("A note block asks while it holds text, and an empty one goes at once")
    func noteBlocks() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let block = entry(.prose, in: context)
        #expect(CollectionEntryDeletion.holding(block, in: context) == nil, "a new, empty note block asks")
        block.text = "   \n"
        #expect(CollectionEntryDeletion.holding(block, in: context) == nil, "a block of spaces asks")
        block.text = "The reader's own paragraph."
        #expect(CollectionEntryDeletion.holding(block, in: context) == .noteBlockText)
        // A block from before rich text: its JSON body, no plain projection yet.
        let legacy = entry(.prose, in: context)
        legacy.richText = Data("{\"runs\":[]}".utf8)
        #expect(CollectionEntryDeletion.holding(legacy, in: context) == .noteBlockText,
                "a block whose text is only in its formatted body goes without asking")
    }

    @Test("A heading asks while it sets a section default, and not for its title alone")
    func headings() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let heading = entry(.heading, in: context)
        heading.text = "The Long Telegram"
        #expect(CollectionEntryDeletion.holding(heading, in: context) == nil,
                "a heading with no defaults asks, though deleting it leaves its entries")
        heading.applyHighlightsOverride = false
        #expect(CollectionEntryDeletion.holding(heading, in: context) == .sectionDefaults)
        heading.applyHighlightsOverride = nil
        heading.bodyDepthOverride = CollectionBodyDepth.index.rawValue
        #expect(CollectionEntryDeletion.holding(heading, in: context) == .sectionDefaults)
    }

    @Test("A document asks for its headnote draft or its own settings, and goes at once at its defaults")
    func documents() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let plain = entry(.document, in: context, documentId: "d475")
        #expect(CollectionEntryDeletion.holding(plain, in: context) == nil, "a document at its defaults asks")

        let drafted = entry(.document, in: context, documentId: "d475")
        let draft = GeneratedSummary(documentId: "d475", volumeId: "frus1946v06", promptId: UUID(),
                                     responseText: "Kennan's case, in brief.", authorship: .userWritten,
                                     isHeadnoteDraft: true)
        context.insert(draft)
        drafted.headnoteSummaryId = draft.id
        #expect(CollectionEntryDeletion.holding(drafted, in: context) == .documentHeadnote)

        // A headnote that is the document's own summary is a choice, not the reader's text: the summary stays.
        let picked = entry(.document, in: context, documentId: "d476")
        let summary = GeneratedSummary(documentId: "d476", volumeId: "frus1946v06", promptId: UUID(),
                                       responseText: "The document's own summary.")
        context.insert(summary)
        picked.headnoteSummaryId = summary.id
        #expect(CollectionEntryDeletion.holding(picked, in: context) == .documentSettings)

        let titled = entry(.document, in: context, documentId: "d477")
        titled.titleOverride = "  "
        #expect(CollectionEntryDeletion.holding(titled, in: context) == nil, "a title of spaces asks")
        titled.titleOverride = "Kennan to Byrnes"
        #expect(CollectionEntryDeletion.holding(titled, in: context) == .documentSettings)

        let chosen = entry(.document, in: context, documentId: "d478")
        chosen.selectedNoteIds = [UUID()]
        #expect(CollectionEntryDeletion.holding(chosen, in: context) == .documentSettings)
        let overridden = entry(.document, in: context, documentId: "d479")
        overridden.includeNotesOverride = false
        #expect(CollectionEntryDeletion.holding(overridden, in: context) == .documentSettings)
    }

    @Test("An excerpt and an apparatus block go at once")
    func excerptsAndApparatus() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let excerpt = entry(.excerpt, in: context, documentId: "d475")
        excerpt.text = "a frozen quotation from the document"
        #expect(CollectionEntryDeletion.holding(excerpt, in: context) == nil)
        let block = entry(.generated, in: context)
        block.generatedBlockType = CollectionGeneratedBlockType.bibliography.rawValue
        #expect(CollectionEntryDeletion.holding(block, in: context) == nil)
    }

    @Test("Each dialog says what goes and what stays, and each row's trash names what it deletes")
    func copy() {
        let all: [CollectionEntryDeletion.Holding] = [.noteBlockText, .sectionDefaults, .documentHeadnote,
                                                      .documentSettings]
        for holding in all {
            #expect(CollectionEntryDeletion.title(for: holding).hasSuffix("?"))
            #expect(CollectionEntryDeletion.message(for: holding).contains("other devices too once they sync"))
        }
        #expect(CollectionEntryDeletion.message(for: .sectionDefaults).contains("The entries under it stay."))
        #expect(CollectionEntryDeletion.message(for: .documentHeadnote).contains("headnote"))
        #expect(!CollectionEntryDeletion.message(for: .documentSettings).contains("headnote"),
                "a row with no headnote draft is said to lose one")
        // Before L19 every row's trash said this, a note block's included.
        let documentHelp = "Remove this document from the collection"
        #expect(CollectionEntryDeletion.trashHelp(for: .document) == documentHelp)
        for kind in [CollectionEntryKind.heading, .prose, .excerpt, .generated] {
            #expect(CollectionEntryDeletion.trashHelp(for: kind) != documentHelp, "\(kind)'s trash calls it a document")
            #expect(!CollectionEntryDeletion.trashLabel(for: kind).contains("entry"), "\(kind)'s trash is unnamed")
        }
    }

    // MARK: The editors' wiring, read from source

    private static func source(_ path: String) throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent(path), encoding: .utf8)
    }

    @Test("Every route that deletes a row goes through the rule, and every row can ask")
    func everyRowDeleteAsks() throws {
        let mac = try Self.source("FRUSExplorer/Collections/MacCollectionManagerView.swift")
        #expect(!mac.contains("onDelete: { deleteEntry("), "a Mac row's trash deletes without the rule")
        #expect(mac.contains(".collectionEntryDeleteConfirmation(for: sortedEntries[row.index].id"),
                "the Mac's rows hang no dialog")
        let editor = try Self.source("FRUSExplorer/Collections/CollectionEditorView.swift")
        #expect(!editor.contains("deleteHeadingOnly(") && !editor.contains("deleteVisibleRow("),
                "the editor keeps a delete that skips the rule")
        #expect(editor.contains(".collectionEntryDeleteConfirmation(for: sortedEntries[row.index].id"),
                "the editor's rows hang no dialog")
        for text in [mac, editor] {
            let asks = text.components(separatedBy: "CollectionEntryDeletion.holding(").count - 1
            #expect(asks >= 1, "an editor never asks the rule")
        }
        // The swipe and Edit's delete, which `.onDelete` delivers, ask before they delete.
        let swipe = try #require(editor.range(of: "private func deleteVisibleRows("))
        let body = editor[swipe.lowerBound...].prefix(1_400)
        #expect(body.contains("CollectionEntryDeletion.holding(") && body.contains("pendingEntryDeletion ="),
                "the swipe deletes a row that holds the reader's work")
    }
}

// MARK: - The preview's refresh list (L36, J20, #1997)

/// A model's stored properties, read from SwiftData's own metadata, and a change to each (L36, J20): what
/// `CollectionPreviewRefreshListTests` walks.
enum StoredPropertyWalk {

    /// Each stored property of `Model`, by name with its key path, as the `@Model` macro lists them in
    /// `schemaMetadata`. Read through `Mirror`, since `Schema.PropertyMetadata` keeps both private: an SDK
    /// that renames them makes this empty, which the suite refuses rather than passing with nothing read.
    static func properties<Model: PersistentModel>(_ type: Model.Type) -> [(name: String, keyPath: AnyKeyPath)] {
        type.schemaMetadata.compactMap { metadata in
            let children = Mirror(reflecting: metadata).children
            guard let name = children.first(where: { $0.label == "name" })?.value as? String,
                  let keyPath = children.first(where: { $0.label == "keypath" })?.value as? AnyKeyPath
            else { return nil }
            return (name, keyPath)
        }
    }

    /// Gives `model`'s property at `keyPath` a value it did not have, or answers `false` for a type this
    /// does not know (a relationship among them).
    static func change<Model>(_ model: Model, at keyPath: AnyKeyPath) -> Bool {
        func change<Value>(_ type: Value.Type, _ next: (Value) -> Value) -> Bool {
            guard let path = keyPath as? ReferenceWritableKeyPath<Model, Value> else { return false }
            model[keyPath: path] = next(model[keyPath: path])
            return true
        }
        return change(String.self) { $0 + "·" }
            || change(String?.self) { ($0 ?? "") + "·" }
            || change(Bool.self) { !$0 }
            || change(Bool?.self) { $0 == true ? false : true }
            || change(Int.self) { $0 + 1 }
            || change(Int?.self) { ($0 ?? 0) + 1 }
            || change(UUID.self) { _ in UUID() }
            || change(UUID?.self) { _ in UUID() }
            || change([UUID].self) { $0 + [UUID()] }
            || change(Data?.self) { ($0 ?? Data()) + [42] }
            || change(Date?.self) { ($0 ?? Date(timeIntervalSince1970: 0)).addingTimeInterval(1) }
    }
}

/// The preview re-resolves on every stored property its page draws (L36, #1997), and a test walks both
/// models to hold it there (J20), so the settings L43 to L49 add cannot be left out of the list.
///
/// On `v2` at `97c4a8a9` the same walk, run against the view's own fingerprint, found four properties the
/// page draws and the fingerprint did not hash: `CollectionEntry.titleOverride` and
/// `Collection.defaultIncludeHeadnote` (the issue's two), `includeProjectProvenance` and
/// `includeMethodAppendix` (the project stamp and the query log, which the issue thought the preview did
/// not draw: since #1463 it builds its metadata with the export sheet's `forExport`).
@MainActor
@Suite("The preview re-resolves on every stored property its page draws (L36, J20, #1997)")
struct CollectionPreviewRefreshListTests {

    private typealias R = CollectionPreviewRefresh

    /// A collection and one document entry of it, every other property at its default.
    private static func fixture() -> (FRUSExplorer.Collection, CollectionEntry) {
        let collection = FRUSExplorer.Collection(name: "The Long Telegram")
        let entry = CollectionEntry(collectionId: collection.id, documentId: "d475", volumeId: "frus1946v06",
                                    sortOrder: 0)
        return (collection, entry)
    }

    private static func fingerprint(_ collection: FRUSExplorer.Collection, _ entries: [CollectionEntry],
                                    project: R.ProjectKey = .noProject) -> Int {
        R.fingerprint(collection: collection, entries: entries, project: project, documentCap: 20, refreshToken: 0)
    }

    @Test("Each stored property, changed alone, moves the fingerprint unless the list names it as not drawn, and one it names does not")
    func everyStoredPropertyIsHashedOrNamed() {
        let collectionProperties = StoredPropertyWalk.properties(FRUSExplorer.Collection.self)
        let entryProperties = StoredPropertyWalk.properties(CollectionEntry.self)
        // A walk that read nothing would pass with nothing checked.
        #expect(collectionProperties.count >= 20, "the walk read \(collectionProperties.count) stored properties of Collection")
        #expect(entryProperties.count >= 25, "the walk read \(entryProperties.count) stored properties of CollectionEntry")
        // What the walk reads is the schema's own list of what is stored.
        let schema = Schema([FRUSExplorer.Collection.self, CollectionEntry.self])
        for (entity, walked) in [("Collection", collectionProperties), ("CollectionEntry", entryProperties)] {
            let stored = Set(schema.entities.first { $0.name == entity }?.properties
                .filter { !$0.isTransient }.map(\.name) ?? [])
            #expect(Set(walked.map(\.name)) == stored, "the walk of \(entity) and its schema disagree")
        }
        // Every name the list gives is a stored property, so an exemption cannot outlive its property.
        let unknown = Set(R.collectionPropertiesNotDrawn.keys).subtracting(collectionProperties.map(\.name))
            .union(Set(R.entryPropertiesNotDrawn.keys).subtracting(entryProperties.map(\.name)))
        #expect(unknown.isEmpty, "the list names as not drawn what neither model stores: \(unknown.sorted())")

        var silent: [String] = [], drawnAfterAll: [String] = [], unknownType: [String] = []
        func walk<Model>(_ model: String, _ properties: [(name: String, keyPath: AnyKeyPath)],
                         notDrawn: [String: String],
                         _ target: (FRUSExplorer.Collection, CollectionEntry) -> Model) {
            for (name, keyPath) in properties {
                let (collection, entry) = Self.fixture()
                let before = Self.fingerprint(collection, [entry])
                guard StoredPropertyWalk.change(target(collection, entry), at: keyPath) else {
                    if notDrawn[name] == nil { unknownType.append("\(model).\(name)") }
                    continue
                }
                let moved = Self.fingerprint(collection, [entry]) != before
                if notDrawn[name] == nil, !moved { silent.append("\(model).\(name)") }
                if notDrawn[name] != nil, moved { drawnAfterAll.append("\(model).\(name)") }
            }
        }
        walk("Collection", collectionProperties, notDrawn: R.collectionPropertiesNotDrawn) { collection, _ in collection }
        walk("CollectionEntry", entryProperties, notDrawn: R.entryPropertiesNotDrawn) { _, entry in entry }
        #expect(silent.isEmpty, """
            changed alone, these leave the preview's fingerprint where it was, so the page would not refresh: \
            hash each in CollectionPreviewRefresh.fingerprint if the page draws it, or name it in the list of \
            what it does not draw, with why: \(silent.joined(separator: ", "))
            """)
        #expect(drawnAfterAll.isEmpty, """
            the list names these as not drawn, yet changing one moves the fingerprint: take each off the list, \
            or out of the hash: \(drawnAfterAll.joined(separator: ", "))
            """)
        #expect(unknownType.isEmpty, """
            the walk cannot change these, a type it does not know: teach StoredPropertyWalk.change(_:at:) \
            their type, or name them in the list with why: \(unknownType.joined(separator: ", "))
            """)
    }

    @Test("A title override, the Headnotes default, the project stamp and the query log each refresh the page (#1997)")
    func theFourThatDidNot() {
        let (collection, entry) = Self.fixture()
        var last = Self.fingerprint(collection, [entry])
        func moves(_ change: () -> Void) -> Bool {
            change()
            let now = Self.fingerprint(collection, [entry])
            defer { last = now }
            return now != last
        }
        #expect(moves { entry.titleOverride = "Kennan's Long Telegram" }, "an entry's title override")
        #expect(moves { collection.defaultIncludeHeadnote = true }, "the Headnotes default, switched alone")
        #expect(moves { collection.includeProjectProvenance = true }, "the project stamp's switch")
        #expect(moves { collection.includeMethodAppendix = true }, "the query log's switch")
    }

    @Test("What the page names of the active project refreshes it while the page names it, and not otherwise")
    func theActiveProject() {
        let (collection, _) = Self.fixture()
        let project = Project(name: "Origins of the Cold War", researchQuestion: "When did containment begin?")
        func key(_ active: Project? = nil) -> R.ProjectKey { R.ProjectKey(collection: collection, activeProject: active ?? project) }
        #expect(key() == R.ProjectKey.noProject, "a page with neither the stamp nor the appendix names no project")
        collection.includeProjectProvenance = true
        let stamped = key()
        #expect(stamped.stampName == "Origins of the Cold War")
        #expect(stamped.stampQuestion == "When did containment begin?")
        project.name = "Containment"
        #expect(key() != stamped, "a renamed project is a different stamp")
        collection.includeProjectProvenance = false
        collection.includeMethodAppendix = true
        #expect(key().stampName == nil && key().appendixProjectId == project.id)
        #expect(key(Project(name: "Another")) != key(), "another project's queries are another appendix")
    }
}

// MARK: - The chosen row (L36, #2004)

/// A row chosen in the outline is its own document's place on the page, past the cap too (L36): the
/// preview's numbering over its entries is the renderer's over the page's documents.
@MainActor
@Suite("A row chosen in the outline is its own document's place on the page, past the cap too (L36, #2004)")
struct CollectionPreviewRevealTests {

    private typealias V = CollectionPreviewView

    /// A document entry of `documentId` in `frus1946v06` at `sortOrder`.
    private static func document(_ documentId: String, _ sortOrder: Int, volume: String = "frus1946v06") -> CollectionEntry {
        CollectionEntry(collectionId: UUID(), documentId: documentId, volumeId: volume, sortOrder: sortOrder)
    }

    /// An entry of `kind` at `sortOrder`.
    private static func entry(_ kind: CollectionEntryKind, _ sortOrder: Int, documentId: String = "",
                              volume: String = "") -> CollectionEntry {
        let entry = CollectionEntry(collectionId: UUID(), documentId: documentId, volumeId: volume, sortOrder: sortOrder)
        entry.entryKind = kind
        entry.text = kind == .heading ? "Part Two" : "A passage."
        return entry
    }

    @Test("A document entered three times: each entry's anchor is its own copy's section on the page")
    func eachCopyIsItsOwnPlace() throws {
        let first = Self.document("d475", 0), other = Self.document("d1", 1), heading = Self.entry(.heading, 2)
        let excerpt = Self.entry(.excerpt, 3, documentId: "d475", volume: "frus1946v06")
        let second = Self.document("d475", 4), third = Self.document("d475", 5)
        // Out of their order, as an outline that was dragged can hold them: the page reads by `sortOrder`.
        let entries = [third, heading, first, excerpt, second, other]
        let anchors = try [first, other, second, third].map { try #require(V.revealTarget(of: $0.id, in: entries)?.anchor) }
        #expect(anchors == ["doc-frus1946v06-d475", "doc-frus1946v06-d1", "doc-frus1946v06-d475_2", "doc-frus1946v06-d475_3"])
        // The page the renderer draws for those entries has a section of each, the anchors its own numbering.
        let items: [CollectionExportItem] = entries.sorted { $0.sortOrder < $1.sortOrder }.compactMap { entry in
            switch entry.entryKind {
            case .document:
                return .document(CollectionExportDocument(documentId: entry.documentId, volumeId: entry.volumeId,
                                                          sortOrder: entry.sortOrder, title: entry.documentId,
                                                          bodyText: "Text of \(entry.documentId)."))
            case .heading: return .heading(entry.text ?? "", level: 1)
            default: return nil
            }
        }
        let html = CollectionItemHTMLRenderer().pageHTML(metadata: CollectionExportMetadata(name: "Copies", note: nil),
                                                         items: items)
        for anchor in anchors {
            #expect(html.components(separatedBy: "<section id=\"\(anchor)\"").count == 2,
                    "the page has no one section \(anchor)")
        }
        #expect(CollectionItemHTMLRenderer.anchorIds(forDocuments: items.documents) == anchors)
    }

    @Test("A document past the first 20 is the one the cap is raised to, and the capped entries then hold it")
    func pastTheCap() throws {
        var entries = (0..<30).map { Self.document("d\($0 + 1)", $0 * 2) }
        entries.insert(Self.entry(.heading, 5), at: 3)
        let chosen = entries.first { $0.documentId == "d23" }!
        let target = try #require(V.revealTarget(of: chosen.id, in: entries))
        #expect(target.ordinal == 23, "a heading is not counted, as capEntries counts")
        #expect(!V.capEntries(entries, cap: V.initialDocumentCap).contains { $0.id == chosen.id })
        #expect(V.capEntries(entries, cap: target.ordinal).contains { $0.id == chosen.id })
        #expect(V.capEntries(entries, cap: target.ordinal).filter { $0.entryKind == .document }.count == 23)
    }

    @Test("A heading, an excerpt, a document with no ids and an entry not in the outline bring nothing into view")
    func notADocument() {
        let heading = Self.entry(.heading, 0), excerpt = Self.entry(.excerpt, 1, documentId: "d475", volume: "frus1946v06")
        let blank = Self.document("", 2, volume: "")
        let entries = [heading, excerpt, blank, Self.document("d475", 3)]
        for entry in [heading, excerpt, blank] { #expect(V.revealTarget(of: entry.id, in: entries) == nil) }
        #expect(V.revealTarget(of: UUID(), in: entries) == nil)
        #expect(V.revealTarget(of: entries[3].id, in: entries)?.ordinal == 2, "the blank document still counts toward the cap")
    }

    @Test("Choosing numbers each choice, choosing nothing changes nothing, and a place is its own collection's")
    func thePlace() {
        let place = CollectionPreviewPlace()
        let row = UUID()
        place.choose(nil)
        #expect(place.chosen == nil)
        place.choose(row)
        place.choose(row)
        #expect(place.chosen == CollectionPreviewPlace.Choice(entryId: row, serial: 2), "choosing a row again chooses it again")
        let collection = UUID()
        place.record(.init(anchor: "doc-frus1946v06-d475", offset: 12, y: 3_400), in: collection)
        #expect(place.mark(in: collection)?.anchor == "doc-frus1946v06-d475")
        #expect(place.mark(in: UUID()) == nil, "another collection's page starts at its top")
        let body: [String: Any] = ["anchor": NSNull(), "offset": 0, "y": 120.5]
        #expect(CollectionPreviewPlace.Mark(messageBody: body)
                == CollectionPreviewPlace.Mark(anchor: nil, offset: 0, y: 120.5))
        #expect(CollectionPreviewPlace.Mark(messageBody: "a string") == nil)
    }
}

// MARK: - Pointing on the Mac (L45)

/// A click on a part of a document in the Mac's preview, with *Show Parts* on, selects that document's own row and
/// brings the part's control into view in the inspector column (L45; the Collections design's §5.3). Held here over
/// the values each step reads, since no test drives the Mac's window; the page's half is held in WebKit below.
@MainActor
@Suite("A click on a part selects its own row and shows the control that sets it (L45)")
struct CollectionPreviewPointingTests {

    private typealias V = CollectionPreviewView

    /// A document entry of `documentId` in `frus1946v06` at `sortOrder`.
    private static func document(_ documentId: String, _ sortOrder: Int, volume: String = "frus1946v06") -> CollectionEntry {
        CollectionEntry(collectionId: UUID(), documentId: documentId, volumeId: volume, sortOrder: sortOrder)
    }

    /// Every role a document's plan has: the parts the page can mark.
    static let everyPart: [CollectionDocumentPlan.Role] = [
        .title, .titleDateLine, .citation, .address, .headnote, .volumeHeading, .dateline, .text, .summary,
        .sourceNote, .seeAlso, .researchNote,
    ]

    @Test("A part's section is its own entry's: each copy of a document entered twice selects its own row")
    func aSectionIsItsEntrys() throws {
        let first = Self.document("d475", 0), other = Self.document("d1", 1)
        let heading = CollectionEntry(collectionId: UUID(), documentId: "", volumeId: "", sortOrder: 2)
        heading.entryKind = .heading
        let blank = Self.document("", 3, volume: "")
        let second = Self.document("d475", 4)
        let entries = [second, heading, first, blank, other]
        for entry in [first, other, second] {
            let anchor = try #require(V.revealTarget(of: entry.id, in: entries)?.anchor)
            #expect(V.entryId(forAnchor: anchor, in: entries) == entry.id, "\(anchor) selects another row")
        }
        #expect(V.entryId(forAnchor: "doc-frus1946v06-d475_2", in: entries) == second.id)
        #expect(V.entryId(forAnchor: "doc-frus1946v06-d999", in: entries) == nil)
        #expect(V.entryId(forAnchor: "doc-frus1946v06-d475_3", in: entries) == nil, "a third copy no entry holds")
    }

    @Test("Every part has a control the column draws, and each control is named as its own label reads")
    func everyPartHasAControl() {
        let expected: [CollectionDocumentPlan.Role: CollectionInspectorControl] = [
            .title: .title, .citation: .title, .titleDateLine: .dateLine, .address: .document, .headnote: .headnote,
            .volumeHeading: .bodyDepth, .dateline: .bodyDepth, .text: .bodyDepth, .summary: .summaryPrompt,
            .sourceNote: .sourceNote, .seeAlso: .seeAlso, .researchNote: .notes,
        ]
        for part in Self.everyPart {
            #expect(CollectionInspectorControl.control(for: part) == expected[part], "\(part) is set by another control")
        }
        #expect(CollectionInspectorControl.sourceNote.name == CollectionSetting.sourceNote.displayName)
        #expect(CollectionInspectorControl.bodyDepth.name == CollectionSetting.bodyDepth.displayName)
        #expect(CollectionInspectorControl.title.name == "Title override")
        #expect(CollectionInspectorControl.allCases.allSatisfy { !$0.name.isEmpty })
        // Every control a part names is one the document's column draws with that id, and none is the column's alone.
        let named = Set(Self.everyPart.map(CollectionInspectorControl.control(for:)))
        #expect(named == Set(CollectionInspectorControl.allCases), "a control no part names: \(Set(CollectionInspectorControl.allCases).subtracting(named))")
    }

    @Test("A row chosen by pointing stays where the reader clicked, and a row chosen after it comes into view again")
    func aPointedRowStaysPut() {
        let place = CollectionPreviewPlace()
        let pointed = UUID(), other = UUID()
        place.point(at: pointed)
        // The pane selects the row and opens its column: two choices, and neither brings the document's top into view.
        place.choose(pointed)
        place.choose(pointed)
        #expect(place.chosen?.entryId == pointed)
        #expect(place.revealedSerial == place.chosen?.serial, "a pointed row's document would be brought into view")
        place.choose(other)
        #expect(place.revealedSerial != place.chosen?.serial, "a row chosen in the outline was not brought into view")
        place.choose(pointed)
        #expect(place.revealedSerial != place.chosen?.serial, "the pointed row chosen again later was not brought into view")
        #expect(place.pointedEntryId == nil)
    }

    @Test("The page's report of a click is read, and nothing else is")
    func theReport() {
        let body: [String: Any] = ["anchor": "doc-frus1946v06-d475", "part": "sourceNote"]
        #expect(CollectionPreviewPoint(messageBody: body) == CollectionPreviewPoint(anchor: "doc-frus1946v06-d475", part: .sourceNote))
        #expect(CollectionPreviewPoint(messageBody: ["anchor": "doc-frus1946v06-d475", "part": "footnotes"]) == nil,
                "a part no line has")
        #expect(CollectionPreviewPoint(messageBody: ["anchor": "", "part": "text"]) == nil)
        #expect(CollectionPreviewPoint(messageBody: "a string") == nil)
    }

    @Test("VoiceOver is told the row, the part and the control, and why a smart collection's document selects nothing")
    func whatVoiceOverIsTold() {
        #expect(CollectionPreviewPointing.announcement(row: "Document 475", part: .sourceNote)
                == "Selected Document 475: Source note. Archival source note is in the inspector.")
        #expect(CollectionPreviewPointing.announcement(row: "The Long Telegram", part: .citation)
                == "Selected The Long Telegram: Citation. Title override is in the inspector.")
        #expect(CollectionPreviewPointing.noRowAnnouncement(part: .text).hasPrefix("Text: this document comes from the saved search"))
    }
}

// MARK: - The iPad's settings column (L59)

/// When the iPad's editor draws a document's settings as a column beside its outline and its preview, and when they are
/// the sheet (L59; the Collections design's §8.1, item 13; the third review's J13): `CollectionSettingsColumnMetrics`
/// at each iPad's widths, with the tab bar at the top, and at an accessibility text size. The column itself, pointing
/// there and the sheet where it gives way are held on the iPad by `CollectionSettingsColumnTests`, a UI suite.
@Suite("The iPad's settings column shows only where every column keeps its width, and never at an accessibility size (L59)")
struct CollectionSettingsColumnMetricsTests {

    private typealias M = CollectionSettingsColumnMetrics

    @Test("The column needs 1,162 points: every iPad but the mini in landscape, and none in portrait")
    func theWidths() {
        #expect(M.minimumWidth == 1_162)
        let landscape: [(name: String, width: CGFloat, shows: Bool)] = [
            ("iPad Pro 13-inch", 1_376, true), ("iPad Air 13-inch", 1_366, true), ("iPad Pro 11-inch", 1_210, true),
            ("iPad Air 11-inch", 1_180, true), ("iPad mini", 1_133, false),
        ]
        for iPad in landscape {
            #expect(M.showsColumn(containerWidth: iPad.width, isAccessibilitySize: false) == iPad.shows,
                    "\(iPad.name) in landscape, \(iPad.width) points")
        }
        for (name, width) in [("iPad Pro 13-inch", 1_032), ("iPad Air 13-inch", 1_024), ("iPad Pro 11-inch", 834),
                              ("iPad Air 11-inch", 820), ("iPad mini", 744)] as [(String, CGFloat)] {
            #expect(!M.showsColumn(containerWidth: width, isAccessibilitySize: false), "\(name) in portrait")
        }
        #expect(M.showsColumn(containerWidth: 1_162, isAccessibilitySize: false))
        #expect(!M.showsColumn(containerWidth: 1_161.5, isAccessibilitySize: false))
        // A 13-inch iPad in landscape with the tab bar drawn as a sidebar has less than the rule's width.
        #expect(!M.showsColumn(containerWidth: 1_376 - 320, isAccessibilitySize: false))
    }

    @Test("At an accessibility text size the settings are the sheet, however wide the editor")
    func anAccessibilitySizeTakesTheSheet() {
        for width: CGFloat in [1_162, 1_376, 2_732] {
            #expect(!M.showsColumn(containerWidth: width, isAccessibilitySize: true), "a column at \(width) points")
        }
    }

    @Test("Beside the column the outline takes what the preview's floor leaves, between 340 and 460")
    func theOutlinesWidth() {
        #expect(M.outlineWidth(containerWidth: 1_376) == 460)
        #expect(M.outlineWidth(containerWidth: 1_210) == 388)
        #expect(M.outlineWidth(containerWidth: 1_162) == 340)
        for width: CGFloat in [1_162, 1_180, 1_210, 1_366, 1_376, 1_600] {
            let outline = M.outlineWidth(containerWidth: width)
            let preview = width - outline - M.columnWidth - M.dividers
            #expect(outline >= M.outlineFloor && outline <= M.outlineWidest, "the outline is \(outline) at \(width)")
            #expect(preview >= M.previewFloor, "the preview keeps \(preview) points at \(width)")
        }
        #expect(M.columnWidth == 340, "the Mac's inspector column's least width, which holds the same settings")
    }

    @Test("A tap in the iPad's preview tells VoiceOver what opened: the document, the part and the control")
    func whatVoiceOverIsToldOnTheIPad() {
        #expect(CollectionPreviewPointing.openedAnnouncement(row: "UI Test Document One", part: .text)
                == "Opened the settings of UI Test Document One: Text. Body depth is in view.")
        #expect(CollectionPreviewPointing.openedAnnouncement(row: "The Long Telegram", part: .citation)
                == "Opened the settings of The Long Telegram: Citation. Title override is in view.")
    }
}

// MARK: - The opening, drawn (L59)

/// A document's settings draw its opening from its plan (L59; the Collections design's §8.1, item 13, and §3.3's three
/// openings): `CollectionOpeningDrawing` over the plan of document 475 of `frus1946v06`, in each opening, with the text
/// printing and not, as the drawing's lines, its italics and what VoiceOver reads.
@Suite("A document's settings draw its opening as its plan prints it (L59)")
struct CollectionOpeningDrawingTests {

    private typealias D = CollectionOpeningDrawing

    static let citation = "_Foreign Relations of the United States_, 1946, Eastern Europe, The Soviet Union, Volume VI, Document 475."
    static let heading = "The Chargé in the Soviet Union (Kennan) to the Secretary of State"
    static let dateline = "Moscow, February 22, 1946—9 p.m."

    private static func lines(title: String? = nil, dateLine: String? = nil, heading: String? = Self.heading,
                              headingLeads: Bool = false, textPrints: Bool = true) -> [D.Line] {
        D.lines(titleOverride: title, dateLine: dateLine, citation: citation, indexedHeader: heading,
                indexedDateline: heading == nil ? nil : dateline, volumeHeadingLeads: headingLeads, textPrints: textPrints)
    }

    @Test("Where the collection opens on the citation, it leads, with the volume's heading and dateline under it")
    func theCitationLeads() {
        let lines = Self.lines()
        #expect(lines.map(\.role) == [.citation, .volumeHeading, .dateline])
        #expect(lines.map(\.isHeading) == [true, false, false])
        #expect(lines.allSatisfy { $0.label == nil })
        #expect(lines.map(\.text) == [Self.citation, Self.heading, Self.dateline])
    }

    @Test("Where it opens on the volume's heading, that leads, the citation a small line above it")
    func theVolumesHeadingLeads() {
        let lines = Self.lines(headingLeads: true)
        #expect(lines.map(\.role) == [.citation, .volumeHeading, .dateline])
        #expect(lines.map(\.isHeading) == [false, true, false])
        #expect(lines.allSatisfy { $0.label == nil })
    }

    @Test("A title of the author's leads in either opening, its date line under it, and As published: marks the volume's")
    func aTitleLeads() {
        for headingLeads in [false, true] {
            let lines = Self.lines(title: "  The Long Telegram ", dateLine: "Moscow, 22 February 1946",
                                   headingLeads: headingLeads)
            #expect(lines.map(\.role) == [.title, .titleDateLine, .citation, .volumeHeading, .dateline])
            #expect(lines.map(\.isHeading) == [true, false, false, false, false])
            #expect(lines.first?.text == "The Long Telegram", "the title is printed trimmed")
            #expect(lines.map(\.label) == [nil, nil, nil, CollectionDocumentPlan.asPublishedLabel, nil])
        }
    }

    @Test("A date line prints only under a title: with none it is not drawn (J41)")
    func aDateLineWithoutATitle() {
        let lines = Self.lines(title: "   ", dateLine: "Moscow, 22 February 1946")
        #expect(!lines.contains { $0.role == .titleDateLine })
        #expect(lines.first?.role == .citation)
    }

    @Test("Where the text does not print, the volume's lines stand as the plan stands them, and not under a leading citation")
    func theTextDoesNotPrint() {
        #expect(Self.lines(textPrints: false).map(\.role) == [.citation])
        let leading = Self.lines(headingLeads: true, textPrints: false)
        #expect(leading.map(\.role) == [.citation, .volumeHeading, .dateline])
        #expect(leading.map(\.isHeading) == [false, true, false])
        let titled = Self.lines(title: "The Long Telegram", textPrints: false)
        #expect(titled.map(\.role) == [.title, .citation, .volumeHeading, .dateline])
        #expect(titled[2].label == CollectionDocumentPlan.asPublishedLabel)
    }

    @Test("With no heading in the index, the opening is the citation, and the title where one is given")
    func noIndexedHeading() {
        #expect(Self.lines(heading: nil).map(\.role) == [.citation])
        #expect(Self.lines(title: "The Long Telegram", heading: nil).map(\.role) == [.title, .citation])
        #expect(D.lines(titleOverride: nil, dateLine: nil, citation: "", indexedHeader: nil, indexedDateline: nil,
                        volumeHeadingLeads: false, textPrints: true).isEmpty,
                "nothing is drawn before the citation has been read")
    }

    @Test("The volume's own number is kept in its heading, as As published: quotes it (decision 197)")
    func theVolumesNumberIsKept() {
        let lines = Self.lines(title: "A Title", heading: "No. 98. Mr. Fish to Mr. Mathews.")
        #expect(lines.first { $0.role == .volumeHeading }?.text == "No. 98. Mr. Fish to Mr. Mathews.")
    }

    @Test("A title's and a citation's _…_ are italic as the web page draws them, and As published: is too; nothing else")
    func italics() {
        let lines = Self.lines(title: "The _Long_ Telegram", dateLine: "the _22nd_")
        let title = D.attributed(lines[0])
        #expect(String(title.characters) == "The Long Telegram")
        #expect(title.runs.contains { $0.inlinePresentationIntent == .emphasized && String(title[$0.range].characters) == "Long" })
        let citation = D.attributed(lines[2])
        #expect(String(citation.characters).hasPrefix("Foreign Relations of the United States, 1946"))
        #expect(citation.runs.first?.inlinePresentationIntent == .emphasized)
        #expect(String(D.attributed(lines[1]).characters) == "the _22nd_", "a date line prints its underscores")
        let published = D.attributed(lines[3])
        #expect(String(published.characters) == "As published: \(Self.heading)")
        #expect(published.runs.first?.inlinePresentationIntent == .emphasized)
        #expect(published.runs.count == 2)
    }

    @Test("VoiceOver reads the opening line by line, by each part's name, the heading's saying it is the heading")
    func whatVoiceOverReads() {
        #expect(D.spoken(Self.lines()) == """
            Opening, as it prints: Citation, the heading: Foreign Relations of the United States, 1946, Eastern Europe, \
            The Soviet Union, Volume VI, Document 475. Volume’s heading: \(Self.heading). Volume’s dateline: \(Self.dateline)
            """, "a line's own period ends the reading once")
        let titled = D.spoken(Self.lines(title: "The Long Telegram", dateLine: "Moscow, 22 February 1946"))
        #expect(titled.hasPrefix("Opening, as it prints: Title, the heading: The Long Telegram. Date line: Moscow, 22 February 1946."))
        #expect(titled.contains("Volume’s heading: As published: \(Self.heading)."))
    }
}

#if os(iOS)
// MARK: - The reader's place, in WebKit (L36)

/// The preview's web view keeps the reader's place when a new page loads, and brings a chosen row's
/// document into view, through the coordinator and the web view the preview builds (L36). In no window,
/// as the reader's harness is: a scroll crosses two processes, so each reading waits for the page and
/// the scroll view to agree (`env_wkwebview_harness_scroll_two_processes`).
///
/// On `v2` at `97c4a8a9`, the same reload through the preview's own load put the reader back at the
/// page's top: the sixth document's section was 7,000 px and more below the view.
@MainActor
@Suite("The preview keeps the reader's place and brings a chosen row into view, in WebKit (L36)", .serialized)
struct CollectionPreviewPlaceWebKitTests {

    /// Documents 1 to `count` of `frus1946v06`, thirty paragraphs each, the first ten more when `grown`.
    static func page(count: Int = 10, grown: Bool = false) -> String {
        let items: [CollectionExportItem] = (1...count).map { n in
            let paragraphs = (1...(n == 1 && grown ? 40 : 30)).map {
                "Paragraph \($0) of document \(n), long enough to wrap across the column more than once, so that the page is tall."
            }
            return .document(CollectionExportDocument(
                documentId: "d\(n)", volumeId: "frus1946v06", sortOrder: n, title: "Document \(n)",
                bodyText: paragraphs.joined(separator: "\n\n"), citation: "FRUS 1946, vol. VI, Document \(n)."))
        }
        var renderer = CollectionItemHTMLRenderer()
        renderer.showsSummaryPlaceholders = true
        return renderer.pageHTML(metadata: CollectionExportMetadata(name: "Place", note: nil), items: items)
    }

    /// The preview's web view and coordinator over `place`, 390 by 600.
    static func preview(_ place: CollectionPreviewPlace) -> (CollectionPreviewWebView.Coordinator, WKWebView) {
        let coordinator = CollectionPreviewWebView.Coordinator(place: place)
        let webView = CollectionPreviewWebView.makeWebView(coordinator: coordinator)
        webView.frame = CGRect(x: 0, y: 0, width: 390, height: 600)
        return (coordinator, webView)
    }

    /// Waits until `coordinator` has landed `count` times, thirty seconds at most.
    static func landed(_ coordinator: CollectionPreviewWebView.Coordinator, _ count: Int) async throws {
        for _ in 0..<600 where coordinator.landings < count { try await Task.sleep(for: .milliseconds(50)) }
        try #require(coordinator.landings >= count, "the preview landed \(coordinator.landings) times of \(count)")
    }

    /// The page's scroll once it and the scroll view agree for three readings 50 ms apart.
    static func settledScrollY(_ webView: WKWebView) async -> Double {
        var agreeing = 0, last = -1.0
        for _ in 0..<100 {
            let page = ((try? await webView.evaluateJavaScript("window.scrollY")) as? Double) ?? -1
            let view = Double(webView.scrollView.contentOffset.y + webView.scrollView.adjustedContentInset.top)
            agreeing = abs(page - view) < 1 && abs(page - last) < 1 ? agreeing + 1 : 0
            last = page
            if agreeing >= 3 { break }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return last
    }

    /// How far `anchor`'s section begins below the top of the view, once the scroll has settled.
    static func viewportTop(of anchor: String, in webView: WKWebView) async throws -> Double {
        _ = await settledScrollY(webView)
        let value = try await webView.evaluateJavaScript("document.getElementById('\(anchor)').getBoundingClientRect().top")
        return try #require(value as? Double, "the page has no \(anchor)")
    }

    /// The place the page reports once the reader stops at `y`: scrolled in the scroll view, where a finger
    /// scrolls, and the page's scroll event sent, as a reader's scroll sends it.
    static func scroll(_ webView: WKWebView, to y: Double, into anchor: String, reportingTo place: CollectionPreviewPlace,
                       in collectionId: UUID) async throws -> CollectionPreviewPlace.Mark {
        webView.scrollView.setContentOffset(CGPoint(x: 0, y: y - webView.scrollView.adjustedContentInset.top), animated: false)
        _ = await settledScrollY(webView)
        _ = try await webView.evaluateJavaScript("window.dispatchEvent(new Event('scroll')); true")
        for _ in 0..<200 where place.mark(in: collectionId)?.anchor != anchor { try await Task.sleep(for: .milliseconds(50)) }
        return try #require(place.mark(in: collectionId), "the page reported no place")
    }

    /// Where `anchor`'s section begins on the page.
    static func pageTop(of anchor: String, in webView: WKWebView) async throws -> Double {
        let value = try await webView.evaluateJavaScript(
            "document.getElementById('\(anchor)').getBoundingClientRect().top + window.scrollY")
        return try #require(value as? Double, "the page has no \(anchor)")
    }

    @Test("A page loaded again, its text grown above the reader, lands them where they were in their document")
    func keepsThePlace() async throws {
        let place = CollectionPreviewPlace(), id = UUID()
        let (coordinator, webView) = Self.preview(place)
        coordinator.show(Self.page(), collectionId: id, reveal: nil, in: webView)
        try await Self.landed(coordinator, 1)
        let six = try await Self.pageTop(of: "doc-frus1946v06-d6", in: webView)
        let mark = try await Self.scroll(webView, to: six + 40, into: "doc-frus1946v06-d6", reportingTo: place, in: id)
        #expect(mark.anchor == "doc-frus1946v06-d6" && abs(mark.offset - 40) < 2, "the page reported \(mark)")
        coordinator.show(Self.page(grown: true), collectionId: id, reveal: nil, in: webView)
        try await Self.landed(coordinator, 2)
        let top = try await Self.viewportTop(of: "doc-frus1946v06-d6", in: webView)
        #expect(abs(top + 40) < 2, "after the page loaded again the sixth document begins \(top) from the view's top, where it began -40")
        let grownSix = try await Self.pageTop(of: "doc-frus1946v06-d6", in: webView)
        #expect(grownSix > six + 100, "the first document did not grow above the reader: \(six) then \(grownSix)")
    }

    @Test("A web view built again lands where the last one left the reader, and another collection's page at its top")
    func aRebuiltPreviewLandsThere() async throws {
        let place = CollectionPreviewPlace(), id = UUID()
        place.record(.init(anchor: "doc-frus1946v06-d4", offset: 25, y: 0), in: id)
        let (coordinator, webView) = Self.preview(place)
        coordinator.show(Self.page(), collectionId: id, reveal: nil, in: webView)
        try await Self.landed(coordinator, 1)
        let top = try await Self.viewportTop(of: "doc-frus1946v06-d4", in: webView)
        #expect(abs(top + 25) < 2, "the rebuilt preview put the fourth document \(top) from the view's top, not -25")
        let (otherCoordinator, otherWebView) = Self.preview(place)
        otherCoordinator.show(Self.page(), collectionId: UUID(), reveal: nil, in: otherWebView)
        try await Self.landed(otherCoordinator, 1)
        let otherScroll = await Self.settledScrollY(otherWebView)
        #expect(otherScroll < 1, "another collection's page opened at another's place, \(otherScroll) down")
    }

    @Test("A chosen row's document comes into view, one the page lacks comes with the page that holds it, and a choice shown once is not shown again")
    func aChosenRow() async throws {
        let place = CollectionPreviewPlace(), id = UUID()
        let (coordinator, webView) = Self.preview(place)
        let ten = Self.page(), eleven = Self.page(count: 11)
        coordinator.show(ten, collectionId: id, reveal: nil, in: webView)
        try await Self.landed(coordinator, 1)
        coordinator.show(ten, collectionId: id, reveal: .init(anchor: "doc-frus1946v06-d8", serial: 1), in: webView)
        try await Self.landed(coordinator, 2)
        let eighth = try await Self.viewportTop(of: "doc-frus1946v06-d8", in: webView)
        #expect(abs(eighth) < 2, "the chosen eighth begins \(eighth) from the view's top")
        #expect(place.revealedSerial == 1)
        // The eleventh is past this page, as a row past the cap is until the page is rendered through it.
        coordinator.show(ten, collectionId: id, reveal: .init(anchor: "doc-frus1946v06-d11", serial: 2), in: webView)
        try await Self.landed(coordinator, 3)
        #expect(place.revealedSerial == 1, "a document the page lacks was counted as shown")
        let stillEighth = try await Self.viewportTop(of: "doc-frus1946v06-d8", in: webView)
        #expect(abs(stillEighth) < 2, "the reader was moved off the eighth, which begins \(stillEighth) from the view's top")
        coordinator.show(eleven, collectionId: id, reveal: .init(anchor: "doc-frus1946v06-d11", serial: 2), in: webView)
        try await Self.landed(coordinator, 4)
        let eleventh = try await Self.viewportTop(of: "doc-frus1946v06-d11", in: webView)
        #expect(abs(eleventh) < 2, "the eleventh begins \(eleventh) from the view's top")
        #expect(place.revealedSerial == 2)
        // The reader scrolls on; a preview built again, with the same choice, keeps their place.
        let three = try await Self.pageTop(of: "doc-frus1946v06-d3", in: webView)
        _ = try await Self.scroll(webView, to: three, into: "doc-frus1946v06-d3", reportingTo: place, in: id)
        let (rebuilt, rebuiltWebView) = Self.preview(place)
        rebuilt.show(eleven, collectionId: id, reveal: .init(anchor: "doc-frus1946v06-d11", serial: 2), in: rebuiltWebView)
        try await Self.landed(rebuilt, 1)
        let third = try await Self.viewportTop(of: "doc-frus1946v06-d3", in: rebuiltWebView)
        #expect(abs(third) < 2, "the rebuilt preview put the third document \(third) from the view's top: the old choice shown again?")
    }
}

// MARK: - Show Parts, in WebKit (L45)

/// The Mac's preview page, with its parts script, through the coordinator and the web view the preview builds (L45;
/// the Collections design's §5.3, the third review's J33 and J34). The script is the same on every platform, so it is
/// held here, on the simulator the unit target runs on; the Mac passes the same parts and reads the same report.
///
/// **Which wins where a click lands on a link inside a part** (J34): with *Show Parts* on, the pointer's click points
/// at the part, and the link, a term's or a person's link or a footnote call does nothing, so the page does not move.
/// From the keyboard, or by VoiceOver, whose activation is a click with no count, the link does what it always did.
/// With *Show Parts* off every click is the page's, as it was before L45. The link the suite clicks is a term's: since
/// L52 (decision 174) it leads to its row in *Abbreviations & Terms*, so a click that is the page's moves the preview to
/// the row. Until L52 the suite clicked a person the volume does not tag, written as a link to `#`, which moved the
/// preview to its top (the third review's A11Y-10); the page now writes such a name as its text.
@MainActor
@Suite("Show Parts outlines and names each part, and a click of the pointer on one points at it, in WebKit (L45)", .serialized)
struct CollectionPreviewPartsWebKitTests {

    private typealias Place = CollectionPreviewPlaceWebKitTests

    /// A telegram whose first paragraph links a term of its volume's list, as d475 links *Dept*, and calls a note, then
    /// thirty more paragraphs, so that a page of six is tall.
    static let telegram: String = {
        let paragraphs = (1...30).map {
            "<p>Paragraph \($0), long enough to wrap across the column more than once, so that the page is tall.</p>"
        }.joined()
        return """
        <div type="document" subtype="historical-document" n="475" xml:id="d475">
          <note rend="inline" type="source">861.00/2–2246: Telegram</note>
          <head>The Chargé in the Soviet Union (Kennan) to the Secretary of State</head>
          <opener><dateline rendition="#right"><placeName>Moscow</placeName>, <date calendar="gregorian" when="1946-02-22">February 22, 1946—9 p.m.</date></dateline></opener>
          <p>511. Answer to <gloss target="#t_Dept1">Dept</gloss>’s 284, Feb 3 [13]<note n="44" xml:id="d475fn44">Not printed.</note> involves questions so intricate.</p>
          \(paragraphs)
        </div>
        """
    }()

    /// Documents 1 to 6, each the telegram with its source note, as the preview draws them: with the preview's
    /// placeholders, and marked where the editor points (the Mac); then *Abbreviations & Terms*, with the row that each
    /// document's *Dept* leads to (L52).
    static func page(marked: Bool = true) async throws -> String {
        var items: [CollectionExportItem] = []
        for n in 1...6 {
            let doc = try await CollectionPartMarkTests.document(telegram, id: "d\(n)", sourceNote: PlanFixtures.earlySource)
            items.append(.document(doc))
        }
        items.append(.generated(CollectionGeneratedBlock(type: .abbreviations, title: "Abbreviations & Terms", rows: [
            CollectionGeneratedRow(text: "Dept", secondaryText: "Department (usually the Department of State) — Documents 1, 2, 3, 4, 5, 6",
                                   linkTargets: [CollectionLinkTarget(kind: .term, volumeId: "frus1946v06", ref: "t_Dept1")]),
        ])))
        var renderer = CollectionItemHTMLRenderer()
        renderer.showsSummaryPlaceholders = true
        renderer.marksParts = marked
        return renderer.pageHTML(metadata: CollectionExportMetadata(name: "Parts", note: nil), items: items)
    }

    /// The preview's web view and coordinator, 390 by 600, its page loaded with the parts `shown` or not, or, for
    /// `nil`, as a device that does not point loads it (iPhone and iPad, and every preview before L45): unmarked, with
    /// no parts script. And the clicks it reports.
    static func loaded(shown: Bool?) async throws -> (CollectionPreviewWebView.Coordinator, WKWebView, Reports) {
        let (coordinator, webView) = Place.preview(CollectionPreviewPlace())
        let reports = Reports()
        coordinator.onPoint = { reports.points.append($0) }
        coordinator.show(try await page(marked: shown != nil), collectionId: UUID(), reveal: nil,
                         parts: shown.map { .init(shown: $0) }, in: webView)
        try await Place.landed(coordinator, 1)
        return (coordinator, webView, reports)
    }

    /// The clicks a page reported.
    @MainActor final class Reports {
        /// In the order they came.
        var points: [CollectionPreviewPoint] = []
    }

    /// Runs `script` in the page and returns its value as a `Bool`. `#require` reads an optional `Bool` as ambiguous
    /// between a condition and a value to unwrap, so the value is given as `Bool?`, to unwrap.
    static func bool(_ script: String, in webView: WKWebView) async throws -> Bool {
        let answer: Bool? = try await webView.evaluateJavaScript(script) as? Bool
        return try #require(answer as Bool?, "the page answered no Bool to \(script)")
    }

    /// Clicks the first element `selector` names inside `anchor`'s section, as the pointer does (`detail` 1) or as the
    /// keyboard and VoiceOver do (`detail` 0), and answers whether the click was stopped.
    static func click(_ selector: String, in anchor: String, detail: Int, webView: WKWebView) async throws -> Bool {
        try await bool("""
        (function () {
          var target = document.querySelector('#\(anchor) \(selector)');
          if (!target) { return null; }
          var event = new MouseEvent('click', { bubbles: true, cancelable: true, view: window, detail: \(detail) });
          target.dispatchEvent(event);
          return event.defaultPrevented;
        })()
        """, in: webView)
    }

    /// Dept's row in *Abbreviations & Terms*, which each document's *Dept* leads to (L52).
    static let deptRow = "term-frus1946v06-t-Dept1"

    /// Whether Dept's row is in the view, as a click that followed its link leaves it, within two seconds.
    static func rowInView(_ webView: WKWebView) async throws -> Bool {
        for _ in 0..<40 {
            let top = try await Place.viewportTop(of: deptRow, in: webView)
            if top >= 0 && top < 600 { return true }
            try await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    /// Scrolls the page to `anchor`'s section and returns the scroll once it settles.
    static func scroll(to anchor: String, in webView: WKWebView) async throws -> Double {
        let top = try await Place.pageTop(of: anchor, in: webView)
        _ = try await webView.evaluateJavaScript("window.scrollTo(0, \(top + 120)); true")
        return await Place.settledScrollY(webView)
    }

    /// Waits up to two seconds for `reports` to hold `count` clicks.
    static func reported(_ reports: Reports, _ count: Int) async {
        for _ in 0..<40 where reports.points.count < count { try? await Task.sleep(for: .milliseconds(50)) }
    }

    @Test("With the parts shown, a pointer's click on a term's link inside the text points at the text, and the page stays (J34)")
    func aClickOnALinkPointsAtItsPart() async throws {
        let (_, webView, reports) = try await Self.loaded(shown: true)
        let before = try await Self.scroll(to: "doc-frus1946v06-d4", in: webView)
        #expect(before > 1_000, "the page did not scroll to the fourth document: \(before)")
        // A term's link leads to its row in Abbreviations & Terms (L52), which on any other page moves the preview there.
        #expect(try await Self.bool("document.querySelector('#doc-frus1946v06-d4 a.gloss').getAttribute('href') === '#\(Self.deptRow)'",
                                    in: webView))
        let stopped = try await Self.click("a.gloss", in: "doc-frus1946v06-d4", detail: 1, webView: webView)
        #expect(stopped, "the click on the link was not stopped")
        await Self.reported(reports, 1)
        #expect(reports.points == [CollectionPreviewPoint(anchor: "doc-frus1946v06-d4", part: .text)])
        // A double click's second click, which selects a word, is stopped and points no second time.
        #expect(try await Self.click("a.gloss", in: "doc-frus1946v06-d4", detail: 2, webView: webView),
                "a double click's second click was let through to the link")
        try await Task.sleep(for: .milliseconds(600))
        #expect(reports.points.count == 1, "a double click pointed \(reports.points.count) times")
        let after = await Place.settledScrollY(webView)
        #expect(abs(after - before) < 2, "the page moved from \(before) to \(after)")
    }

    @Test("From the keyboard the link answers, and with the parts hidden every click is the page's, as before L45")
    func theLinkWinsElsewhere() async throws {
        // The keyboard's activation, and VoiceOver's: a click with no count.
        let (_, shownView, shownReports) = try await Self.loaded(shown: true)
        _ = try await Self.scroll(to: "doc-frus1946v06-d4", in: shownView)
        let keyboard = try await Self.click("a.gloss", in: "doc-frus1946v06-d4", detail: 0, webView: shownView)
        #expect(!keyboard, "a click with no count was stopped")
        #expect(try await Self.rowInView(shownView), "the term's link did not answer the keyboard")
        #expect(shownReports.points.isEmpty, "a click with no count was reported as pointing")
        // The control: with the parts hidden, the pointer's click on the same link moves the page to the term's row.
        let (_, hiddenView, hiddenReports) = try await Self.loaded(shown: false)
        let before = try await Self.scroll(to: "doc-frus1946v06-d4", in: hiddenView)
        #expect(before > 1_000)
        let stopped = try await Self.click("a.gloss", in: "doc-frus1946v06-d4", detail: 1, webView: hiddenView)
        #expect(!stopped, "a click was stopped with the parts hidden")
        #expect(try await Self.rowInView(hiddenView), "with the parts hidden the term's link does not move the page to its row")
        try await Task.sleep(for: .milliseconds(300))
        #expect(hiddenReports.points.isEmpty)
        // The page of a device that does not point is the page every preview drew before L45, byte for byte (decision
        // 183; J34), and there the same click moves the preview to the row: what the exported page does (L52).
        let (_, baseView, baseReports) = try await Self.loaded(shown: nil)
        let baseBefore = try await Self.scroll(to: "doc-frus1946v06-d4", in: baseView)
        #expect(baseBefore > 1_000)
        #expect(!(try await Self.click("a.gloss", in: "doc-frus1946v06-d4", detail: 1, webView: baseView)))
        #expect(try await Self.rowInView(baseView), "on the unpointed page the term's link did not move the preview to its row")
        #expect(baseReports.points.isEmpty)
        #expect(try await Self.bool("document.querySelectorAll('[data-part], .frus-part-name').length === 0 && !window.FRUSPreviewParts",
                                    in: baseView), "a device that does not point has parts or the parts script")
    }

    @Test("Where nothing points, the preview's page and its script are the ones every preview loaded before L45")
    func theUnpointedPageIsUnchanged() async throws {
        let html = try await Self.page(marked: false)
        let landing: (anchor: String?, mark: CollectionPreviewPlace.Mark?) = (nil, nil)
        let base = "<script>\n\(CollectionPreviewWebView.placeScript)\n"
            + "\(CollectionPreviewWebView.Coordinator.landingCall(anchor: nil, mark: nil));\n</script>\n"
        let expected = html.replacingOccurrences(of: "</body>", with: base + "</body>")
        #expect(CollectionPreviewWebView.Coordinator.page(html, landing: landing) == expected)
        #expect(!html.contains("data-part"))
    }

    @Test("A pointer's click on a footnote call points at the text and leaves its note closed; with the parts hidden it opens")
    func aCallStaysClosed() async throws {
        let open = "(function () { var b = document.querySelector('#doc-frus1946v06-d2 button.fn-marker');"
            + " var n = b && document.getElementById(b.getAttribute('popovertarget')); return !!n && n.matches(':popover-open'); })()"
        let (_, webView, reports) = try await Self.loaded(shown: true)
        #expect(try await Self.click("button.fn-marker", in: "doc-frus1946v06-d2", detail: 1, webView: webView))
        #expect(!(try await Self.bool(open, in: webView)), "the note opened under a click that pointed")
        await Self.reported(reports, 1)
        #expect(reports.points.first == CollectionPreviewPoint(anchor: "doc-frus1946v06-d2", part: .text))
        let (_, hiddenView, _) = try await Self.loaded(shown: false)
        #expect(!(try await Self.click("button.fn-marker", in: "doc-frus1946v06-d2", detail: 1, webView: hiddenView)))
        #expect(try await Self.bool(open, in: hiddenView), "with the parts hidden the call does not open its note")
    }

    @Test("Each part is outlined and named in text with the parts shown, and nothing is named with them hidden; no part is a control (J33)")
    func namesAreText() async throws {
        let check = """
        (function () {
          var parts = document.querySelectorAll('[data-part]');
          if (parts.length < 6) { return 'only ' + parts.length + ' parts'; }
          for (var i = 0; i < parts.length; i++) {
            var p = parts[i], name = p.firstElementChild;
            if (!name || name.className !== 'frus-part-name') { return p.getAttribute('data-part') + ' has no name'; }
            if (name.textContent !== p.getAttribute('data-part-name')) { return 'the name reads ' + name.textContent; }
            if (p.hasAttribute('role') || p.hasAttribute('tabindex')) { return p.getAttribute('data-part') + ' is a control'; }
          }
          var link = document.querySelector('[data-part] a.gloss');
          if (!link || link.tabIndex < 0) { return 'the link inside a part lost its tab stop'; }
          return getComputedStyle(parts[0].firstElementChild).display + ' ' + getComputedStyle(parts[0]).outlineStyle;
        })()
        """
        let (coordinator, webView, _) = try await Self.loaded(shown: true)
        #expect(try await webView.evaluateJavaScript(check) as? String == "block dashed")
        // Hidden without loading the page again: told, and no landing.
        coordinator.show(try await Self.page(), collectionId: UUID(), reveal: nil, parts: .init(shown: false), in: webView)
        for _ in 0..<40 where coordinator.partsTold < 2 { try await Task.sleep(for: .milliseconds(50)) }
        #expect(coordinator.landings == 1, "hiding the parts loaded the page again")
        #expect(try await webView.evaluateJavaScript(check) as? String == "none none")
    }

    @Test("A click outside a part, on the contents list, is the page's")
    func outsideAPart() async throws {
        let (_, webView, reports) = try await Self.loaded(shown: true)
        let stopped = try await Self.bool("""
        (function () {
          var row = document.querySelector('nav a[href="#doc-frus1946v06-d5"]');
          var event = new MouseEvent('click', { bubbles: true, cancelable: true, view: window, detail: 1 });
          row.dispatchEvent(event);
          return event.defaultPrevented;
        })()
        """, in: webView)
        #expect(!stopped)
        for _ in 0..<40 { if try await Place.viewportTop(of: "doc-frus1946v06-d5", in: webView) < 2 { break } }
        #expect(abs(try await Place.viewportTop(of: "doc-frus1946v06-d5", in: webView)) < 2, "the contents row did not lead to its document")
        try await Task.sleep(for: .milliseconds(300))
        #expect(reports.points.isEmpty)
    }

    @Test("The part pointed at stays where it was when the view narrows, as when the Mac's column opens beside it")
    func thePointedPartStays() async throws {
        let (_, webView, reports) = try await Self.loaded(shown: true)
        _ = try await Self.scroll(to: "doc-frus1946v06-d4", in: webView)
        let topOf = "document.querySelector('#doc-frus1946v06-d4 [data-part=\\'sourceNote\\']').getBoundingClientRect().top"
        _ = try await webView.evaluateJavaScript("document.querySelector('#doc-frus1946v06-d4 [data-part=\\'sourceNote\\']').scrollIntoView(); window.scrollBy(0, -200); true")
        _ = await Place.settledScrollY(webView)
        let before = try #require(try await webView.evaluateJavaScript(topOf) as? Double)
        #expect(try await Self.click(".source-note", in: "doc-frus1946v06-d4", detail: 1, webView: webView))
        // The view narrows at once and in steps, as the Mac's column opens at the click, animated: several resizes,
        // which a scroll by an amount added up on this simulator, the part 5,400 px from where it was (L45's own run).
        for width in [360.0, 330, 300] {
            webView.frame = CGRect(x: 0, y: 0, width: width, height: 600)
            try await Task.sleep(for: .milliseconds(40))
        }
        await Self.reported(reports, 1)
        #expect(reports.points.first?.part == .sourceNote)
        var after = before
        for _ in 0..<40 {
            try await Task.sleep(for: .milliseconds(50))
            after = try #require(try await webView.evaluateJavaScript(topOf) as? Double)
            let width = try await webView.evaluateJavaScript("window.innerWidth") as? Double ?? 0
            if width < 310, abs(after - before) < 2 { break }
        }
        #expect(abs(after - before) < 2, "the source note moved from \(before) to \(after) when the view narrowed")
    }
}
#endif

// MARK: - L50: the line of coverage in the app

/// The line of coverage (L50; the Collections design's §8.2, A1) where the app reads it: under a block's tick in step 2
/// and on its row in the outline (`CollectionApparatusRows.coverageLine(for:in:index:)`, over the model and the bundled
/// file), through the app's own data source (`CollectionContentResolver`, which passes `VolumeAnnotationsStore.shared`),
/// and in the PDF, which only the app draws. The rule and the other two formats are `CollectionCoverageTests`'.
@Suite("L50: the line of coverage in the app")
@MainActor
struct CollectionCoverageAppTests {

    /// The eight telegrams of Run 1: documents 470, 473 to 477, 480 and 486 of `frus1946v06`, whose editors tagged no one.
    static let telegrams = ["d470", "d473", "d474", "d475", "d476", "d477", "d480", "d486"]

    /// The one-volume sentence for the Persons Index.
    static let noOneInOneVolume = "The editors did not tag people in this collection’s one volume, so no one is listed."

    /// A collection of the eight telegrams with a Persons Index and a Sources & Archives block, as Run 1's.
    private static func runOne(in context: ModelContext) throws -> (Collection, [CollectionEntry]) {
        let collection = Collection(name: "Eight telegrams")
        context.insert(collection)
        var entries: [CollectionEntry] = []
        for (position, documentId) in telegrams.enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: documentId, volumeId: "frus1946v06",
                                        sortOrder: position)
            entry.collection = collection
            context.insert(entry)
            entries.append(entry)
        }
        for (offset, type) in [CollectionGeneratedBlockType.personsIndex, .archivalSources].enumerated() {
            let block = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "",
                                        sortOrder: telegrams.count + offset)
            block.entryKind = .generated
            block.generatedBlockType = type.rawValue
            block.collection = collection
            context.insert(block)
            entries.append(block)
        }
        try context.save()
        return (collection, entries)
    }

    @Test("The tick and the row say before an export what the collection's volumes give a block")
    func theTickAndTheRow() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let (collection, entries) = try Self.runOne(in: context)
        #expect(CollectionApparatusRows.coverageLine(for: .personsIndex, in: collection) == Self.noOneInOneVolume)
        #expect(CollectionApparatusRows.coverageLine(for: .archivalSources, in: collection) == nil,
                "frus1946v06 writes source notes: nothing to say")
        for type in [CollectionGeneratedBlockType.bibliography, .chronology, .thematicIndex, .noteOnTheText] {
            #expect(CollectionApparatusRows.coverageLine(for: type, in: collection) == nil, "\(type)")
        }

        // A second volume, whose editors tagged people: the line says which part is listed.
        let tagged = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: "frus1961-63v11", sortOrder: 20)
        tagged.collection = collection
        context.insert(tagged)
        #expect(CollectionApparatusRows.coverageLine(for: .personsIndex, in: collection)
                == "The editors tagged people in 1 of this collection’s 2 volumes, and only that volume’s people are listed.")
        // A row deleted and not yet saved is out of the outline, as step 2 reads it.
        context.delete(tagged)
        #expect(CollectionApparatusRows.coverageLine(for: .personsIndex, in: collection) == Self.noOneInOneVolume)

        // The row reads its own entry's collection, so the two editors pass nothing new.
        let row = try #require(entries.first { $0.generatedBlockType == CollectionGeneratedBlockType.personsIndex.rawValue })
        #expect(CollectionApparatusRows.coverageLine(for: .personsIndex, in: row.collection) == Self.noOneInOneVolume)
        #expect(CollectionApparatusRows.coverageLine(for: .personsIndex, in: nil) == nil)

        // A smart collection's documents are its saved search's, which neither step 2 nor the outline runs.
        collection.savedSearchId = UUID()
        #expect(CollectionApparatusRows.coverageLine(for: .personsIndex, in: collection) == nil)
    }

    @Test("A collection with no document, or with no file, says nothing")
    func nothingToSay() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let empty = Collection(name: "Empty")
        context.insert(empty)
        #expect(CollectionApparatusRows.coverageLine(for: .personsIndex, in: empty) == nil)
        let (collection, _) = try Self.runOne(in: context)
        #expect(CollectionApparatusRows.coverageLine(for: .personsIndex, in: collection, index: nil) == nil)
    }

    @Test("The app's data source passes the bundled file: Run 1's Persons Index says why it lists no one")
    func throughTheAppsDataSource() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let (collection, entries) = try Self.runOne(in: context)
        let resolver = CollectionContentResolver(appState: AppState(), modelContext: context)
        let items = try await resolver.resolve(collection: collection, entries: entries, allNotes: [], purpose: .preview)
        let blocks = items.compactMap { item -> CollectionGeneratedBlock? in
            if case .generated(let block) = item { return block } else { return nil }
        }
        let persons = try #require(blocks.first { $0.type == .personsIndex })
        #expect(persons.coverageLine == Self.noOneInOneVolume)
        #expect(persons.rows.isEmpty, "the line stands in the place of Nothing to list: \(persons.rows.map(\.text))")
        let sources = try #require(blocks.first { $0.type == .archivalSources })
        #expect(sources.coverageLine == nil)
    }

    @Test("The PDF prints the line under the block's title")
    func inThePDF() async throws {
        let items: [CollectionExportItem] = [
            .generated(CollectionGeneratedBlock(type: .personsIndex, title: "Persons Index", rows: [],
                                                coverageLine: Self.noOneInOneVolume)),
            .generated(CollectionGeneratedBlock(type: .archivalSources, title: "Sources & Archives",
                                                rows: [CollectionGeneratedRow(text: "Lot 72 D 316, RG 59")],
                                                coverageLine: "The editors wrote source notes in 1 of this collection’s 2 volumes, and only that volume’s sources are listed.")),
        ]
        let url = try await PDFCollectionExporter().export(metadata: CollectionExportMetadata(name: "Coverage", note: nil),
                                                           items: items)
        let pdf = try #require(PDFDocument(data: try Data(contentsOf: url)))
        let text = (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n")
        // A line wraps where the page is narrower than the sentence, so the words are read with their spaces.
        let words = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        #expect(words.contains(Self.noOneInOneVolume), "\(words)")
        #expect(words.contains("only that volume’s sources are listed. Lot 72 D 316, RG 59"),
                "the line comes before the block's rows: \(words)")
    }
}

// MARK: - L51: Documents Cited, Not Included, and See also by page, in the app

/// *Documents Cited, Not Included* and the *See also* line by page (L51) where the app reads them: through its own data
/// source (`CollectionContentResolver`), which reads the cross-reference store's references with index version 76's
/// page and resolution (`CrossReferenceStore.citedReferences(forDocuments:)`). The fixture is d669's note "Ante,
/// p. 931.", which the index stores as d659, the first of the two documents that begin on p. 931
/// (`CitedPageFixtures`). The rule and the formats are `DocumentsCitedTests`' and `DocumentsCitedGapTests`'.
@Suite("L51: Documents Cited, Not Included, and See also by page, in the app")
@MainActor
struct DocumentsCitedAppTests {

    /// A collection of `documents` of `frus1946v06` with its See also on and a *Documents Cited, Not Included* block.
    private static func collection(_ documents: [String], in context: ModelContext) throws -> (Collection, [CollectionEntry]) {
        let collection = Collection(name: "By page")
        collection.defaultIncludeRelatedDocuments = true
        context.insert(collection)
        var entries: [CollectionEntry] = []
        for (position, documentId) in documents.enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: documentId, volumeId: "frus1946v06",
                                        sortOrder: position)
            entry.collection = collection
            context.insert(entry)
            entries.append(entry)
        }
        let block = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "", sortOrder: documents.count)
        block.entryKind = .generated
        block.generatedBlockType = CollectionGeneratedBlockType.documentsCited.rawValue
        block.collection = collection
        context.insert(block)
        entries.append(block)
        try context.save()
        return (collection, entries)
    }

    @Test("The app's data source reads the store's references: See also names the document on the page, the block the page")
    func throughTheAppsDataSource() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSDocumentsCited-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let appState = AppState()
        appState.crossReferenceStore = try CitedPageFixtures.store(in: dir)
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let resolver = CollectionContentResolver(appState: appState, modelContext: context)

        // The collection holds d660, which begins on the page the note cites: See also names it, with the page, and the
        // block, which lists what the collection does not hold, has nothing to list.
        let (beside, besideEntries) = try Self.collection(["d669", "d660"], in: context)
        let items = try await resolver.resolve(collection: beside, entries: besideEntries, allNotes: [], purpose: .preview)
        let d669 = try #require(items.documents.first { $0.documentId == "d669" })
        #expect(d669.relatedDocumentCitations == ["_FRUS_, 1946, vol. VI, doc. 660 (p. 931)."])
        let besideBlock = try #require(items.compactMap { item -> CollectionGeneratedBlock? in
            if case .generated(let block) = item { return block } else { return nil }
        }.first)
        #expect(besideBlock.rows.map(\.text) == [CollectionGeneratedBlocks.emptyRowText])

        // The collection holds d669 alone: the block lists the page as the note cites it, and every document on it.
        let (alone, aloneEntries) = try Self.collection(["d669"], in: context)
        let aloneItems = try await resolver.resolve(collection: alone, entries: aloneEntries, allNotes: [], purpose: .preview)
        let block = try #require(aloneItems.compactMap { item -> CollectionGeneratedBlock? in
            if case .generated(let block) = item { return block } else { return nil }
        }.first)
        #expect(block.title == "Documents Cited, Not Included")
        #expect(block.rows.map(\.text) == ["_FRUS_, 1946, vol. VI, p. 931.", "_FRUS_, 1946, vol. VI, doc. 669."])
        #expect(block.rows.first?.secondaryText
                == "Documents 659 and 660 begin on this page; the note does not say which.")
        #expect(block.rows.map(\.indentLevel) == [0, 1])
    }
}

// MARK: - L53: Archival Files Cited, in the app

/// *Archival Files Cited* (L53) where the app reads it: through its own data source (`CollectionContentResolver`), which
/// passes the index the app holds, and the assembly's blocks' source, which reads the documents' `external_citations`
/// from it as the Archives Visit packet does. The fixture is d474 and d475 of `frus1946v06`, indexed by the kit's pipeline
/// (`ArchivalFilesFixtures`); the block's rules are `ArchivalFilesCitedTests`' and `ArchivalFilesCitedGapTests`'.
@Suite("L53: Archival Files Cited, in the app")
@MainActor
struct ArchivalFilesCitedAppTests {

    @Test("The app's data source reads the index's pointers: the files d474's and d475's notes name, each under its file")
    func throughTheAppsDataSource() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSArchivalFiles-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let appState = AppState()
        appState.indexingPipeline = try await ArchivalFilesFixtures.pipeline(in: dir)
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let resolver = CollectionContentResolver(appState: appState, modelContext: context)

        let collection = Collection(name: "Two telegrams")
        context.insert(collection)
        var entries: [CollectionEntry] = []
        for (position, documentId) in ["d474", "d475"].enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: documentId, volumeId: "frus1946v06",
                                        sortOrder: position)
            entry.collection = collection
            context.insert(entry)
            entries.append(entry)
        }
        let block = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "", sortOrder: 2)
        block.entryKind = .generated
        block.generatedBlockType = CollectionGeneratedBlockType.archivalFilesCited.rawValue
        block.collection = collection
        context.insert(block)
        entries.append(block)
        try context.save()

        let items = try await resolver.resolve(collection: collection, entries: entries, allNotes: [], purpose: .preview)
        let resolved = try #require(items.compactMap { item -> CollectionGeneratedBlock? in
            if case .generated(let block) = item { return block } else { return nil }
        }.first)
        #expect(resolved.title == "Archival Files Cited")
        #expect(resolved.rows.map(\.text) == ["Central Files, 761.00", "_FRUS_, 1946, vol. VI, doc. 474, note 39.",
                                              "Central Files, 861.00", "_FRUS_, 1946, vol. VI, doc. 474, note 39.",
                                              "_FRUS_, 1946, vol. VI, doc. 475, note 44."], "\(resolved.rows.map(\.text))")
        #expect(resolved.rows.map(\.secondaryText) == [nil, "761.00/2–1146", nil, "861.00/2–1246", "861.00/2–1246"])
        #expect(resolved.coverageLine == CollectionGeneratedBlocks.archivalFilesCitedLine)
    }
}
