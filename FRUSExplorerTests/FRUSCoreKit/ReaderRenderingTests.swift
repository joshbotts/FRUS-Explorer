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

// MARK: - ReaderRenderingTests

/// The reader's lookups and converter (`ReaderRendering.swift`), which `DocumentViewModel.load`
/// and FRUS Explorer Light both render through. The page they produce is pinned by the web
/// edition's golden HTML; these pin the rules the lookups carry.
@Suite("Reader rendering — the lookups the reader resolves a document's links against")
struct ReaderRenderingTests {

    private let persons = [
        PersonEntry(ref: "p_AD1", name: "Acheson, Dean"),
        PersonEntry(ref: "p_KGF1", name: "Kennan, George F."),
        PersonEntry(ref: "p_AD1", name: "Acheson, Dean G."),
    ]

    private let terms = [
        GlossEntry(ref: "t_NSC1", term: "NSC", definition: "National Security Council"),
        GlossEntry(ref: "t_JCS1", term: "JCS", definition: "Joint Chiefs of Staff"),
        GlossEntry(ref: "t_NSC2", term: "nsc", definition: "the Council"),
    ]

    @Test("Persons and terms are keyed by ref, and terms by lowercased text; a repeated key keeps its last entry")
    func lookupsKeyTheEntries() {
        let lookups = ReaderLookups(persons: persons, terms: terms)
        #expect(lookups.personsByRef.count == 2)
        #expect(lookups.personsByRef["p_AD1"]?.name == "Acheson, Dean G.")
        #expect(lookups.termsByRef.count == 3)
        #expect(lookups.termsByRef["t_NSC1"]?.definition == "National Security Council")
        #expect(lookups.termsByText.count == 2)
        #expect(lookups.termsByText["nsc"]?.ref == "t_NSC2")
        #expect(lookups.termsByText["NSC"] == nil)
    }

    @Test("The reader's converter resolves persons and terms by ref, and an <abbr> by its text in any case")
    func converterResolvesThroughTheLookups() {
        let converter = ASTToRenderNodeConverter(
            readerOf: "frus1961-63v06", lookups: ReaderLookups(persons: persons, terms: terms), brokenRefs: nil)
        #expect(converter.volumeId == "frus1961-63v06")
        #expect(converter.personLookup?("p_KGF1")?.name == "Kennan, George F.")
        #expect(converter.personLookup?("p_none") == nil)
        #expect(converter.glossLookup?("t_JCS1")?.term == "JCS")
        #expect(converter.abbrLookup?("JcS")?.ref == "t_JCS1")
        #expect(converter.abbrLookup?("NSC")?.ref == "t_NSC2")
        // No index: nothing is degraded.
        #expect(converter.brokenRefLookup?("#dX") == nil)
    }

    @Test("A broken reference is degraded by the index for the converter's volume only")
    func brokenReferencesAreVolumeScoped() throws {
        let json = """
        {"schemaVersion":1,"generated":"2026-10-04","corpusVolumeCount":1,"seriesVolumeCount":1,\
        "totalBroken":1,"fullDetail":true,"records":[\
        {"sv":"frus1901","sd":"d1","t":"#dX","r":"unknownAnchor","rv":"frus1901","ra":"dX"}]}
        """
        let index = try JSONDecoder().decode(BrokenRefsIndex.self, from: Data(json.utf8))
        let lookups = ReaderLookups(persons: [], terms: [])
        let inVolume = ASTToRenderNodeConverter(readerOf: "frus1901", lookups: lookups, brokenRefs: index)
        #expect(inVolume.brokenRefLookup?("#dX")?.reason == "unknownAnchor")
        #expect(inVolume.brokenRefLookup?("#d1") == nil)
        let elsewhere = ASTToRenderNodeConverter(readerOf: "frus1902", lookups: lookups, brokenRefs: index)
        #expect(elsewhere.brokenRefLookup?("#dX") == nil)
    }
}

// MARK: - A document that names its people and terms on @ana (#1599)

/// 1981–88 vol. XVI names the people and terms each document mentions on the document div's
/// `ana` attribute and marks none of them in the text. These tests follow one such document from
/// the file to the three places it has to arrive: the parse, the index's person mentions, and the
/// two lists the reader writes below it.
///
/// The fixture's first document names two people and three terms that the volume's lists hold,
/// and, each once: a person twice, an id no list holds, and a person in another file's list.
@Suite("A document names its people and terms on @ana (#1599)")
struct NamedReferencesTests {

    private static let volumeId = "frus1981-88v16"

    /// What `d1`'s `ana` holds, in the order written.
    private static let pointers = [
        "#p_ARVD_1", "#p_BF_1", "#t_EXDIS_1", "#t_OAS_1", "#t_RD_1",
        "#p_ARVD_1", "#x_NOLIST_1", "frus1981-88v11#p_HAMJ_1",
    ]

    private static func volumeXML(d1Ana: String?) -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>Test</title></titleStmt></fileDesc></teiHeader>
          <text>
            <front>
              <div type="section" xml:id="persons"><head>Persons</head>
                <list>
                  <item><hi rend="strong"><persName xml:id="p_ARVD_1">Allen, Richard V. “Dick”</persName></hi>, Assistant to the President</item>
                  <item><hi rend="strong"><persName xml:id="p_BF_1">Belaúnde Terry, Fernando</persName></hi>, President of Peru</item>
                  <item><hi rend="strong"><persName xml:id="p_HAMJ_1">Haig, Alexander Meigs, Jr.</persName></hi>, Secretary of State</item>
                </list>
              </div>
              <div type="section" xml:id="terms"><head>Abbreviations and Terms</head>
                <list>
                  <item><term xml:id="t_EXDIS_1">Exdis</term>, exclusive distribution</item>
                  <item><term xml:id="t_OAS_1">OAS</term>, Organization of American States</item>
                  <item><term xml:id="t_RD_1">R&amp;D</term>, research and development</item>
                </list>
              </div>
            </front>
            <body>
              <div type="chapter" xml:id="ch7"><head>Ecuador</head>
                <div type="document" xml:id="d1" n="1"\(d1Ana.map { " ana=\"\($0)\"" } ?? "")>
                  <head>1. Telegram From the Department of State</head>
                  <p>The Secretary met the President.<note n="1" xml:id="d1fn1" type="source">Source: Department of State.</note></p>
                </div>
                <div type="document" xml:id="d2" n="2">
                  <head>2. Memorandum</head>
                  <p>A call on <persName corresp="#p_BF_1">Belaúnde</persName>.</p>
                </div>
                <div type="document" xml:id="d3" n="3" ana="#p_BF_1 #p_HAMJ_1">
                  <head>3. Telegram</head>
                  <p><persName corresp="#p_BF_1">Belaúnde</persName> replied.</p>
                </div>
                <div type="document" xml:id="d4" n="4" ana="#t_OAS_1">
                  <head>4. Note</head>
                  <p>Text.</p>
                </div>
              </div>
            </body>
          </text>
        </TEI>
        """
    }

    /// A folder holding the fixture as the volume's file.
    private func makeVolume(d1Ana: String? = NamedReferencesTests.pointers.joined(separator: " ")) throws
        -> (dir: URL, url: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSNamedRefs-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let url = volumes.appendingPathComponent("\(Self.volumeId).xml")
        try Self.volumeXML(d1Ana: d1Ana).write(to: url, atomically: true, encoding: .utf8)
        return (dir, url)
    }

    /// The model the reader's converter makes of `documentId`, through the volume's own lists.
    private func readerModel(of documentId: String, in url: URL) async throws -> FRUSDocumentRenderModel {
        let parser = FRUSDocumentParser()
        let full = try await parser.parseVolumeFull(volumeURL: url)
        // The reader parses the one document it opens.
        let document = try #require(try await parser.parseDocument(documentId: documentId, volumeURL: url))
        var converter = ASTToRenderNodeConverter(
            readerOf: Self.volumeId,
            lookups: ReaderLookups(persons: full.persons, terms: full.terms), brokenRefs: nil)
        return converter.convert(document)
    }

    // MARK: The parse

    @Test("The parse carries the pointers as written, and none for a document without the attribute")
    func theParseCarriesThePointers() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let documents = try await FRUSDocumentParser().parse(volumeURL: url)
        let byId = Dictionary(uniqueKeysWithValues: documents.map { ($0.documentId, $0) })
        #expect(byId["d1"]?.annotatedReferences == Self.pointers)
        #expect(byId["d2"]?.annotatedReferences == [])
        #expect(byId["d3"]?.annotatedReferences == ["#p_BF_1", "#p_HAMJ_1"])
        // The reader's parse of one document carries them too.
        let one = try #require(try await FRUSDocumentParser().parseDocument(documentId: "d1", volumeURL: url))
        #expect(one.annotatedReferences == Self.pointers)
    }

    @Test("A copy of the document keeps its pointers")
    func copiesKeepThePointers() {
        let document = FRUSDocumentAST(documentId: "d1", nodes: [.paragraph(children: [.text("Text.")])],
                                       annotatedReferences: ["#p_BF_1"])
        #expect(document.carrying([]).annotatedReferences == ["#p_BF_1"])
        #expect(document.applyingClassificationOverride(isEditorialNote: true).annotatedReferences
                == ["#p_BF_1"])
    }

    @Test("A pointer names an id of its own volume, and nothing in another file")
    func whatAPointerNames() {
        #expect(FRUSDocumentAST.annotatedId("#p_BF_1") == "p_BF_1")
        #expect(FRUSDocumentAST.annotatedId("p_BF_1") == "p_BF_1")
        #expect(FRUSDocumentAST.annotatedId("frus1981-88v11#p_BF_1") == nil)
        #expect(FRUSDocumentAST.annotatedId("#") == nil)
        #expect(FRUSDocumentAST.annotatedId("") == nil)
        #expect(FRUSDocumentAST.annotatedPointers(" #p_BF_1\n   #t_OAS_1 ") == ["#p_BF_1", "#t_OAS_1"])
        #expect(FRUSDocumentAST.annotatedPointers(nil) == [])
    }

    // MARK: The index

    @Test("A person mention is a pointer the volume's persons list holds")
    func whichPointersArePersons() {
        let listed: Set<String> = ["p_ARVD_1", "p_BF_1", "p_HAMJ_1"]
        // One pointer for each way of not being one: a term, an id no list holds, and a person of
        // this list named through another file.
        #expect(IndexingPipeline.annotatedPersonRefs(["#p_BF_1"], persons: listed) == ["p_BF_1"])
        #expect(IndexingPipeline.annotatedPersonRefs(["#t_OAS_1"], persons: listed) == [])
        #expect(IndexingPipeline.annotatedPersonRefs(["#p_NOLIST_1"], persons: listed) == [])
        #expect(IndexingPipeline.annotatedPersonRefs(["frus1981-88v11#p_HAMJ_1"], persons: listed) == [])
        #expect(IndexingPipeline.annotatedPersonRefs(Self.pointers, persons: listed) == ["p_ARVD_1", "p_BF_1"])
    }

    @Test("Indexing stores the mentions, beside the ones the text marks")
    func indexingStoresTheMentions() async throws {
        let (dir, _) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        try await pipeline.indexVolume(Self.volumeId)
        let mentions = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
        func persons(_ documentId: String) async throws -> [String] {
            try await mentions.personRefs(forDocumentId: documentId, volumeId: Self.volumeId)
        }
        // Named on `@ana` alone: the two its list holds, the repeated one once.
        #expect(try await persons("d1") == ["p_ARVD_1", "p_BF_1"])
        // Marked in the text alone, as before.
        #expect(try await persons("d2") == ["p_BF_1"])
        // Both ways: the person named twice is one mention.
        #expect(try await persons("d3") == ["p_BF_1", "p_HAMJ_1"])
        // Terms alone: no person.
        #expect(try await persons("d4") == [])
    }

    // MARK: The reader

    @Test("The reader lists the persons and the terms below the document, each as its link")
    func theReaderListsThem() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let model = try await readerModel(of: "d1", in: url)
        // Each pointer once, in the document's order, as the entry of the volume's own list.
        #expect(model.listedReferences.persons.map(\.ref) == ["p_ARVD_1", "p_BF_1"])
        #expect(model.listedReferences.persons.map(\.name)
                == ["Allen, Richard V. “Dick”", "Belaúnde Terry, Fernando"])
        #expect(model.listedReferences.persons.first?.description?.contains("Assistant to the President") == true)
        #expect(model.listedReferences.terms.map(\.ref) == ["t_EXDIS_1", "t_OAS_1", "t_RD_1"])
        #expect(model.listedReferences.terms.map(\.term) == ["Exdis", "OAS", "R&D"])
        #expect(model.listedReferences.terms.first?.definition == "exclusive distribution")

        let page = FRUSRenderNodeHTMLSerializer.reader.serialize(model)
        let section = """
            <section class="named-references"><hr class="fn-rule">\
            <h2 class="fn-section-heading">Persons</h2><ul class="named-list">\
            <li><a class="pers-name" href="frusexplorer://person/p_ARVD_1">Allen, Richard V. “Dick”</a></li>\
            <li><a class="pers-name" href="frusexplorer://person/p_BF_1">Belaúnde Terry, Fernando</a></li></ul>\
            <h2 class="fn-section-heading">Abbreviations &amp; Terms</h2><ul class="named-list">\
            <li><a class="gloss" href="frusexplorer://gloss/t_EXDIS_1">Exdis</a></li>\
            <li><a class="gloss" href="frusexplorer://gloss/t_OAS_1">OAS</a></li>\
            <li><a class="gloss" href="frusexplorer://gloss/t_RD_1">R&amp;D</a></li></ul></section>
            """
        // After everything the document prints, its footnotes section included.
        #expect(page.hasSuffix("</ol></section>" + section))
        #expect(page.components(separatedBy: "named-references").count == 2)
        // The reader's other serializer, a host's own, writes the same lists.
        let hosted = FRUSRenderNodeHTMLSerializer.reader(figureURL: { _ in nil }).serialize(model)
        #expect(hosted.hasSuffix(section))
    }

    @Test("Each link is one the reader answers")
    func theLinksAreReaderLinks() throws {
        #expect(FRUSURLScheme.readerLink(from: try #require(URL(string: "frusexplorer://person/p_ARVD_1")))
                == .person(ref: "p_ARVD_1"))
        #expect(FRUSURLScheme.readerLink(from: try #require(URL(string: "frusexplorer://gloss/t_EXDIS_1")))
                == .gloss(ref: "t_EXDIS_1"))
    }

    #if !SWIFT_PACKAGE // FRUSURLSchemeHandler is the app's
    /// The app answers a tap from the model it registered, which until this held only the links
    /// in the body and the footnotes: on an iPhone the first build of the lists opened "Person
    /// Information Unavailable" for every name. This drives the handler the web view calls.
    @Test("A tap on a listed person or term gives the app the volume's own entry")
    @MainActor
    func theAppAnswersATapOnAListedEntry() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let handler = FRUSURLSchemeHandler()
        handler.register(model: try await readerModel(of: "d1", in: url))

        var person: PersonEntry?, term: GlossEntry?
        var personCalls = 0, termCalls = 0
        handler.onPersonTap = { person = $0; personCalls += 1 }
        handler.onGlossTap = { term = $0; termCalls += 1 }

        handler.dispatch(url: try #require(URL(string: "frusexplorer://person/p_BF_1")))
        #expect(personCalls == 1)
        #expect(person?.name == "Belaúnde Terry, Fernando")
        #expect(person?.description?.contains("President of Peru") == true)

        handler.dispatch(url: try #require(URL(string: "frusexplorer://gloss/t_OAS_1")))
        #expect(termCalls == 1)
        #expect(term?.term == "OAS")
        #expect(term?.definition == "Organization of American States")

        // A person the document does not name is still not one of its page's.
        handler.dispatch(url: try #require(URL(string: "frusexplorer://person/p_HAMJ_1")))
        #expect(personCalls == 2 && person == nil)
    }
    #endif

    @Test("A document that names only terms has no Persons heading, and one that names nothing has no lists")
    func onlyWhatIsNamed() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let termsOnly = FRUSRenderNodeHTMLSerializer.reader.serialize(try await readerModel(of: "d4", in: url))
        #expect(termsOnly.hasSuffix("""
            <section class="named-references"><hr class="fn-rule">\
            <h2 class="fn-section-heading">Abbreviations &amp; Terms</h2><ul class="named-list">\
            <li><a class="gloss" href="frusexplorer://gloss/t_OAS_1">OAS</a></li></ul></section>
            """))
        #expect(!termsOnly.contains(">Persons<"))

        let unnamed = try await readerModel(of: "d2", in: url)
        #expect(unnamed.listedReferences.isEmpty)
        #expect(!FRUSRenderNodeHTMLSerializer.reader.serialize(unnamed).contains("named-references"))
    }

    @Test("An export writes no lists, and a converter with no lookups resolves none")
    func exportsAreUnchanged() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let model = try await readerModel(of: "d1", in: url)
        #expect(!model.listedReferences.isEmpty)
        #expect(!FRUSRenderNodeHTMLSerializer().serialize(model).contains("named-references"))

        let document = try #require(try await FRUSDocumentParser().parseDocument(documentId: "d1", volumeURL: url))
        var bare = ASTToRenderNodeConverter(volumeId: Self.volumeId)
        #expect(bare.convert(document).listedReferences.isEmpty)
    }

    @Test("The lists are no part of the document's text: its rendering version does not move")
    func theFlatTextIsUnchanged() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let (plainDir, plainURL) = try makeVolume(d1Ana: nil)
        defer { try? FileManager.default.removeItem(at: plainDir) }
        let named = try await readerModel(of: "d1", in: url)
        let plain = try await readerModel(of: "d1", in: plainURL)
        #expect(!named.listedReferences.isEmpty && plain.listedReferences.isEmpty)
        #expect(ASTToRenderNodeConverter.renderingVersion(for: named)
                == ASTToRenderNodeConverter.renderingVersion(for: plain))
        // And the body the offset engine walks is byte for byte the same.
        let namedPage = FRUSRenderNodeHTMLSerializer.reader.serialize(named)
        let plainPage = FRUSRenderNodeHTMLSerializer.reader.serialize(plain)
        #expect(namedPage.hasPrefix(plainPage))
    }
}

// MARK: - Words of the book's own, tagged as a source note (L173)

/// Documents in which the volume's file tags words the book prints, such as "[Extract.]", as a source note (the owner's
/// answer 795), each cut down to what the tests read: three of 1906 and earlier, whose volumes print no source notes,
/// and three later ones. ``despatch`` prints a real source note alone.
///
/// Version history:
///   1.0 — L173: initial implementation
enum PrintedMarkFixtures {

    /// One document, and the volume it stands in.
    struct Document: Sendable, CustomTestStringConvertible {
        let volume: String
        let id: String
        /// What the document's `<div>` holds.
        let body: String
        /// The words of the book's own, each as it is drawn, with its footnote's mark, and the text drawn after it.
        let marks: [(drawn: String, next: String)]
        /// The document's real source note, where it prints one.
        var sourceNote: String?
        /// The numbers of its other notes, as printed.
        var labels: [String] = []

        /// The marks printed in brackets, without a footnote's number: words that stand nowhere else in the document.
        var bracketed: [String] {
            marks.filter { $0.drawn.hasPrefix("[") }.map { String($0.drawn.prefix { $0 != "]" }) + "]" }
        }

        /// The document's `<div>`, as the volume holds it.
        var xml: String {
            """
            <div type="document" subtype="historical-document" n="\(id.dropFirst())" xml:id="\(id)">\(body)</div>
            """
        }

        var testDescription: String { "\(volume) \(id)" }
    }

    /// `frus1861` d5: the words on a line of their own between the heading and the opener.
    static let letter = Document(volume: "frus1861", id: "d5", body: """
        <head><hi rend="italic">Mr. <persName type="from">Seward</persName> to Mr. <persName type="to">Judd</persName>.</hi></head>
        <note rend="inline" type="source">[Extract.]</note>
        <opener>
        <seg rendition="#left">No. 1.]</seg>
        <dateline rendition="#right"><hi rend="smallcaps">Department of State</hi>,<lb/><placeName><hi rend="italic">Washington</hi>,</placeName> <date calendar="gregorian" when="1861-03-22"><hi rend="italic">March</hi> 22, 1861</date>.</dateline>
        </opener>
        <p><hi rend="smallcaps">Sir</hi>: Contrary to what usually happens in giving instructions to a minister going abroad, I am directed by the President to ask you to fix your attention in the first instance, and to keep it constantly fixed, on the actual condition of affairs at home.</p>
        <p>The Union was formed upon popular consent and must always practically stand on the same basis.</p>
        """, marks: [("[Extract.]", "No. 1.]")])

    /// `frus1867p2` d154: a letter with a footnote of its own, and the two enclosures it names, each under its letter.
    static let enclosures = Document(volume: "frus1867p2", id: "d154", body: """
        <head><persName type="from">Mr. Kilpatrick</persName> to <persName type="to">Mr. Seward</persName></head>
        <opener>
        <seg rendition="#left">No. 39.]</seg>
        <dateline rendition="#right"><placeName><hi rend="smallcaps">Legation of the United States,</hi> <hi rend="italic">Valparaiso, Chili,</hi></placeName> <date calendar="gregorian" when="1867-02-02"><hi rend="italic">February</hi> 2, 1867</date>.</dateline>
        </opener>
        <p><hi rend="smallcaps">Sir:</hi> I have the honor to state that your important despatch<note n="*" xml:id="d154fn1">For this despatch see instruction No. 36 of December 20, 1866, to United States minister to Peru.</note> No. 30, extending the good offices of the United States to the allied republics met me.</p>
        <closer><signed>J. KILPATRICK.</signed></closer>
        <frus:attachment>
        <note rend="inline" type="source">A.</note>
        <head><persName type="from">Mr. Kilpatrick</persName> to <persName type="to">Mr. Covarrubias</persName></head>
        <opener><dateline rendition="#right"><placeName><hi rend="italic">Valparaiso, Chili,</hi></placeName> <date calendar="gregorian" when="1867-01-23"><hi rend="italic">January</hi> 23, 1867</date>.</dateline></opener>
        <p><hi rend="smallcaps">Sir:</hi> I have the honor to transmit to your excellency a copy of a communication received from my government.</p>
        <closer><signed>J. KILPATRICK.</signed></closer>
        </frus:attachment>
        <frus:attachment>
        <note rend="inline" type="source">B.</note>
        <opener><seg rendition="#center">[Translation.]</seg></opener>
        <head><persName type="from">Señor Covarrubias</persName> to <persName type="to">Mr. Kilpatrick</persName></head>
        <p><hi rend="smallcaps">Sir</hi>: I have had the honor to receive the note which your excellency has been pleased to send me, dated the 23d instant.</p>
        <closer><signed>ALVARO COVARRUBIAS,</signed></closer>
        </frus:attachment>
        """, marks: [("A.", "Mr. Kilpatrick to Mr. Covarrubias"), ("B.", "[Translation.]")], labels: ["*"])

    /// `frus1863p2` d293: the words above the heading, with a footnote of their own.
    static let circular = Document(volume: "frus1863p2", id: "d293", body: """
        <note rend="inline" type="source">[Circular.]<note n="*" xml:id="d293fn1">Same to other legations in Europe.</note></note>
        <head><persName type="from">Mr. Seward</persName> to <persName type="to">Mr. Koerner</persName></head>
        <opener><dateline rendition="#right"><placeName><hi rend="smallcaps">Department of State</hi>, <hi rend="italic">Washington</hi>,</placeName> <date calendar="gregorian" when="1863-06-16"><hi rend="italic">June</hi> 16, 1863.</date></dateline></opener>
        <p><hi rend="smallcaps">Sir:</hi> The military situation in the southwest remains unchanged.</p>
        <closer><signed>WILLIAM H. SEWARD.</signed></closer>
        """, marks: [("[Circular.]*", "Mr. Seward to Mr. Koerner")], labels: ["*"])

    /// `frus1909` d32: the file's number between the heading and the opener, which says where the despatch is kept.
    static let despatch = Document(volume: "frus1909", id: "d32", body: """
        <head><hi rend="italic">The <gloss type="from">Secretary of State</gloss> to Chargé <persName type="to">O’Shaughnessy</persName>.</hi></head>
        <note rend="inline" type="source">File No. 14867/7.</note>
        <opener><dateline rendition="#right"><placeName><hi rend="smallcaps">Department of State</hi>,<lb/><hi rend="italic">Washington</hi></placeName>, <date calendar="gregorian" when="1909-11-01"><hi rend="italic">November 1, 1909</hi></date>.</dateline>
        <seg rendition="#left">No. 374.]</seg></opener>
        <p><hi rend="smallcaps">Sir</hi>: I inclose for the embassy’s information copy of a note<note n="1" xml:id="d32fn3">Supra, note of October 25.</note> to the ambassador of Austria-Hungary.</p>
        <p>I am, etc.,</p>
        """, marks: [], sourceNote: "File No. 14867/7.", labels: ["1"])

    /// `frus1952-54v09p1` d339: a letter whose file number stands above the heading, and its enclosure under a mark.
    static let laterEnclosure = Document(volume: "frus1952-54v09p1", id: "d339", body: """
        <note rend="inline" type="source">886A.2553/4–1654</note>
        <head>No. 339<lb/><hi rend="italic">The Secretary of Defense (<persName type="from">Wilson</persName>) to the <gloss type="to">Secretary of State</gloss></hi><note n="1" xml:id="d339fn1">The source text was attached to a memorandum by Cottman to Hadsel, dated Apr. 20, not printed.</note></head>
        <opener><seg rendition="#left"><hi rend="smallcaps">secret</hi></seg>
        <dateline rendition="#right"><placeName><hi rend="smallcaps">Washington</hi></placeName>, <date calendar="gregorian" when="1954-04-16">April 16, 1954</date>.</dateline></opener>
        <p><hi rend="smallcaps">Dear Mr. Secretary:</hi> I should like to call your attention to the prospective conclusion of an agreement between the Saudi Arabian Government and the A. S. Onassis Company, as reported in American Embassy Jidda cable number 333 of 6 February 54.<note n="2" xml:id="d339fn2">Document 329.</note></p>
        <closer><signed><hi rend="smallcaps">C. E. Wilson</hi></signed></closer>
        <frus:attachment>
        <note rend="inline" type="source">[Enclosure]</note>
        <opener><dateline rendition="#right">[<placeName><hi rend="smallcaps">Washington</hi></placeName>,] <date calendar="gregorian" when="1954-03-18">March 18, 1954</date>.</dateline></opener>
        <p><hi rend="smallcaps">My Dear Mr. Secretary:</hi> I refer to a recent State Department telegram which reported the prospective conclusion of an agreement.</p>
        </frus:attachment>
        """, marks: [("[Enclosure]", "[Washington,] March 18, 1954.")], sourceNote: "886A.2553/4–1654", labels: ["1", "2"])

    /// `frus1955-57v15` d105: a memorandum whose heading calls its source note, and its attachment under a mark that holds
    /// a footnote.
    static let laterAttachment = Document(volume: "frus1955-57v15", id: "d105", body: """
        <head>105. Memorandum From the Secretary of State’s Special Assistant (<persName type="from">Russell</persName>) to the <gloss type="to">Secretary of State</gloss><note n="1" type="source" xml:id="d105fn1">Source: Department of State, NEA Files: Lot 59 D 518, Cost of Arab-Israel Settlement. Top Secret; Alpha.</note></head>
        <opener><dateline rendition="#right"><placeName><hi rend="italic">Washington</hi></placeName>, <date calendar="gregorian" when="1956-02-20"><hi rend="italic">February 20, 1956</hi></date>.</dateline></opener>
        <p>I am listing in a separate memorandum<note n="2" xml:id="d105fn2">Not printed.</note> some of the points which I suggest for Mr. Anderson’s use.</p>
        <frus:attachment>
        <note rend="inline" type="source"><hi rend="strong">[Attachment]</hi><note n="3" xml:id="d105fn3">Top Secret; Alpha.</note></note>
        <opener><dateline rendition="#right"><date calendar="gregorian" when="1956-02-17"><hi rend="italic">February 17, 1956.</hi></date></dateline></opener>
        <p rend="center">A. THE NEGEV</p>
        <p>This could be phrased in more general terms as the cession of the central Negev.</p>
        </frus:attachment>
        """, marks: [("[Attachment]3", "February 17, 1956.")],
        sourceNote: "Source: Department of State, NEA Files: Lot 59 D 518, Cost of Arab-Israel Settlement. Top Secret; Alpha.",
        labels: ["2", "3"])

    /// `frus1948v02` d260: one of the ten later documents whose only note is a mark, so that nothing says where it's kept.
    static let laterAppendix = Document(volume: "frus1948v02", id: "d260", body: """
        <note rend="inline" type="source">Appendix “A”</note>
        <opener><seg rendition="#center">[Translation]</seg></opener>
        <head><hi rend="smallcaps">Comments of the Ministers-President Conference Regarding Document</hi> I</head>
        <opener><seg rendition="#left"><hi rend="smallcaps">restricted</hi></seg>
        <dateline rendition="#right">[<placeName><hi rend="smallcaps">Koblenz</hi></placeName>, <date calendar="gregorian" when="1948-07-10">July 10, 1948</date>.]</dateline></opener>
        <p rend="flushleft">Subject: Constituent Assembly</p>
        <p>The Ministers-President will assume the powers delegated to them on 1 July 1948 by the Military Governors of the American, British and French Zones.</p>
        """, marks: [("Appendix “A”", "[Translation]")])

    /// The documents that hold such words.
    static let marked = [letter, enclosures, circular, laterEnclosure, laterAttachment, laterAppendix]

    /// Converts `document` as the reader does. With `volumeKnown` false, as a converter that isn't told its volume does:
    /// every note stays a note, as it did before the row.
    static func model(_ document: Document, volumeKnown: Bool = true) async throws -> FRUSDocumentRenderModel {
        try await ListShapeFixtures.renderModel(
            document.xml, converter: ASTToRenderNodeConverter(volumeId: volumeKnown ? document.volume : nil))
    }

    /// `words` without white space, so that what's drawn after what can be read whatever elements hold it.
    static func compact(_ words: String) -> String { words.filter { !$0.isWhitespace } }
}

/// What the page does with words of the book's own that a volume's file tags as a source note (the owner's answer 795).
///
/// Until L173 it drew the archival symbol in their place, under the name "Source note", with the words behind it and in
/// the Footnotes list, and handed them to Source Explorer. `FRUSOffsetEngineTests` and `ListLabelSelectionTests` hold
/// the page's text to the highlights' in a web view.
@Suite("The page prints words of the book's own that its file tags as a source note (L173)")
struct PrintedMarkRenderingTests {

    typealias F = PrintedMarkFixtures

    /// What the reader's page of `document` draws, its tags taken out and its white space with them.
    private func drawn(_ document: F.Document) async throws -> String {
        F.compact(FRUSRenderNodeHTMLSerializer.reader.serialize(try await F.model(document))
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression))
    }

    @Test("The words stand once, where the book prints them", arguments: PrintedMarkFixtures.marked)
    func theWordsStandInTheirPlace(_ document: PrintedMarkFixtures.Document) async throws {
        let page = try await drawn(document)
        for mark in document.marks {
            #expect(page.contains(F.compact(mark.drawn + mark.next)), "“\(mark.drawn)” isn't above “\(mark.next)”: \(page)")
        }
        for words in document.bracketed {
            #expect(page.components(separatedBy: words).count == 2, "“\(words)” stands more than once: \(page)")
        }
        let model = try await F.model(document)
        #expect(model.sourceNoteKeys.count == (document.sourceNote == nil ? 0 : 1), "\(model.sourceNoteKeys)")
        if let note = document.sourceNote { #expect(page.contains(F.compact(note)), "the source note is gone: \(page)") }
    }

    @Test("A letter whose only note was such words has no symbol, no “Source note” and no list of footnotes")
    func nothingIsLeftOfTheNote() async throws {
        let page = FRUSRenderNodeHTMLSerializer.reader.serialize(try await F.model(F.letter))
        #expect(page.contains("<p class=\"body printed-mark\" data-skip=\"1\">[Extract.]</p>"), "\(page)")
        #expect(page.components(separatedBy: "[Extract.]").count == 2, "the words stand more than once: \(page)")
        #expect(!page.contains("fn-marker") && !page.contains("fn-section-heading"), "\(page)")
        #expect(!page.localizedCaseInsensitiveContains("source note"), "\(page)")
    }

    @Test("A footnote inside the words keeps its mark after them and its text among the footnotes")
    func aFootnoteInsideTheWords() async throws {
        for (document, words, note, text) in [
            (F.circular, "[Circular.]", "x-d293fn1", "Same to other legations in Europe."),
            (F.laterAttachment, "<strong>[Attachment]</strong>", "x-d105fn3", "Top Secret; Alpha.")] {
            let model = try await F.model(document)
            let page = FRUSRenderNodeHTMLSerializer.reader.serialize(model)
            #expect(page.contains("<p class=\"body printed-mark\" data-skip=\"1\">\(words)<button class=\"fn-marker\""), "\(page)")
            #expect(page.contains("popovertarget=\"fn-\(note)\""), "\(page)")
            #expect(page.contains(text), "\(page)")
            // What an export asks before it prints a note: whether the text calls it.
            let calls = FRUSDocumentRenderModel.callKeys(in: model.bodyNodes)
            #expect(calls.contains(note), "\(calls)")
        }
    }

    @Test("No highlight moves: the text that highlights are measured on is what it was", arguments: PrintedMarkFixtures.marked)
    func noHighlightMoves(_ document: PrintedMarkFixtures.Document) async throws {
        let now = try await F.model(document), before = try await F.model(document, volumeKnown: false)
        #expect(before.sourceNoteKeys.count == now.sourceNoteKeys.count + document.marks.count,
                "the fixture's notes aren't the ones turned into words")
        #expect(buildFlatText(from: now) == buildFlatText(from: before))
        #expect(ASTToRenderNodeConverter.renderingVersion(for: now)
                == ASTToRenderNodeConverter.renderingVersion(for: before))
        for words in document.bracketed { #expect(!buildFlatText(from: now).contains(words)) }
    }

    @Test("A highlight made before the row is drawn on its own words, and one that crosses the mark leaves it whole")
    func aHighlightStaysOnItsWords() async throws {
        let chosen = "to keep it constantly fixed"
        let before = buildFlatText(from: try await F.model(F.letter, volumeKnown: false))
        let start = NSRange(try #require(before.range(of: chosen)), in: before).location
        let reader = FRUSRenderNodeHTMLSerializer.reader
        let page = reader.serialize(try await F.model(F.letter))
        let one = reader.injectHighlights(into: page, highlights: [
            ExportHighlight(startOffset: start, endOffset: start + chosen.utf16.count, color: .yellow)])
        #expect(one.contains("<mark class=\"hl-yellow\">\(chosen)</mark>"), "\(one)")
        let across = reader.injectHighlights(into: page, highlights: [
            ExportHighlight(startOffset: 4, endOffset: start, color: .yellow)])
        #expect(across.contains("<p class=\"body printed-mark\" data-skip=\"1\">[Extract.]</p>"), "\(across)")
        #expect(across.components(separatedBy: "<mark").count == across.components(separatedBy: "</mark>").count)
        #expect(across.components(separatedBy: "<mark").count > 2, "the highlight is drawn on one side alone: \(across)")
    }

    @Test("Every other note keeps its key, its number and its place", arguments: PrintedMarkFixtures.marked)
    func otherNotesAreUnchanged(_ document: PrintedMarkFixtures.Document) async throws {
        func notes(_ model: FRUSDocumentRenderModel) -> [String] {
            model.footnotes.compactMap { note in
                guard case .footnoteBody(let id, let type, _, let number, let label, _) = note, type != .source else { return nil }
                return "\(FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: number)) \(number) \(label ?? "none")"
            }
        }
        let now = notes(try await F.model(document)), before = notes(try await F.model(document, volumeKnown: false))
        #expect(now == before)
        #expect(now.count == document.labels.count, "\(now)")
    }

    @Test("From 1907 on, the file's number above a despatch stays its source note")
    func aSourceNoteStays() async throws {
        let model = try await F.model(F.despatch)
        #expect(model.sourceNoteKeys.count == 1)
        let page = FRUSRenderNodeHTMLSerializer.reader.serialize(model)
        #expect(!page.contains("printed-mark"))
        #expect(page.contains("fn-marker-unnumbered") && page.contains("File No. 14867/7."), "\(page)")
    }
}
