// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
import SwiftData
@testable import FRUSExplorer
#endif
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - Fixture Helpers

private func makeVolume(
    title: String,
    editors: [String],
    generalEditor: String? = nil,
    publicationDate: String = "1972",
    publicationPlace: String = "Washington",
    publisher: String = "Government Printing Office"
) -> FRUSVolumeMetadata {
    FRUSVolumeMetadata(
        title: title,
        editors: editors,
        generalEditor: generalEditor,
        publicationDate: publicationDate,
        publicationPlace: publicationPlace,
        publisher: publisher
    )
}

private func makeDocument(
    documentId: String = "d1",
    documentNumber: String? = "1",
    header: String = "Memorandum of Conversation",
    dateline: String? = "Washington, January 20, 1969."
) -> FRUSDocumentMetadata {
    FRUSDocumentMetadata(
        documentId: documentId,
        documentNumber: documentNumber,
        header: header,
        dateline: dateline
    )
}

// MARK: - CitationFormatterTests

struct CitationFormatterTests {

    private let formatter = HistoryAtStateCitationFormatter()

    // MARK: - Standard Citation

    @Test("Standard citation with two editors produces correct output")
    func standardCitation() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972",
            editors: ["Louis J. Smith", "David H. Herschler"],
            generalEditor: "David S. Patterson",
            publicationDate: "1972"
        )
        let doc = makeDocument(documentNumber: "1")

        let result = formatter.format(document: doc, volume: volume)

        #expect(result == "_Foreign Relations of the United States_, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972, eds. Louis J. Smith and David H. Herschler (Washington: Government Printing Office, 1972), Document 1.")
    }

    // MARK: - Multiple Editors

    @Test("Three editors use Oxford comma format")
    func multipleEditors() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1969–1976, Volume XIX, Part 1, Korea, 1969–1972",
            editors: ["Daniel J. Lawler", "Erin R. Mahan", "Adam M. Howard"],
            publicationDate: "2010"
        )
        let doc = makeDocument(documentNumber: "75")

        let result = formatter.format(document: doc, volume: volume)

        #expect(result == "_Foreign Relations of the United States_, 1969–1976, Volume XIX, Part 1, Korea, 1969–1972, eds. Daniel J. Lawler, Erin R. Mahan, and Adam M. Howard (Washington: Government Printing Office, 2010), Document 75.")
    }

    @Test("Single editor uses singular 'ed.' prefix")
    func singleEditor() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1977–1980, Volume I, Foundations of Foreign Policy",
            editors: ["Kristin L. Ahlberg"],
            publicationDate: "2014"
        )
        let doc = makeDocument(documentNumber: "12")

        let result = formatter.format(document: doc, volume: volume)

        #expect(result.contains("ed. Kristin L. Ahlberg"))
        #expect(!result.contains("eds."))
    }

    // MARK: - No Dateline

    @Test("Document without dateline produces identical citation to one with dateline")
    func noDateline() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972",
            editors: ["Louis J. Smith", "David H. Herschler"],
            publicationDate: "1972"
        )
        let docWithDateline = makeDocument(documentNumber: "5", dateline: "Washington, March 15, 1969.")
        let docWithoutDateline = makeDocument(documentNumber: "5", dateline: nil)

        let withDateline = formatter.format(document: docWithDateline, volume: volume)
        let withoutDateline = formatter.format(document: docWithoutDateline, volume: volume)

        // Dateline is not part of the history.state.gov citation style
        #expect(withDateline == withoutDateline)
        #expect(!withDateline.contains("Washington, March 15"))
    }

    // MARK: - Editorial Note (No Document Number)

    @Test("Editorial note without document number omits 'Document N' and ends with period")
    func editorialNote() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972",
            editors: ["Louis J. Smith", "David H. Herschler"],
            publicationDate: "1972"
        )
        let doc = FRUSDocumentMetadata(
            documentId: "edn-01",
            documentNumber: nil,
            header: "Editorial Note",
            dateline: nil
        )

        let result = formatter.format(document: doc, volume: volume)

        #expect(!result.contains("Document"))
        #expect(result.hasSuffix("."))
        #expect(result == "_Foreign Relations of the United States_, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972, eds. Louis J. Smith and David H. Herschler (Washington: Government Printing Office, 1972).")
    }

    // MARK: - Subseries

    @Test("Subseries identifier appears correctly after italicized series name")
    func subseriesInCitation() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1977–1980, Volume XXXVIII, Part 1, Foundations of Foreign Policy",
            editors: ["Adam M. Howard"],
            publicationDate: "2015",
            publisher: "United States Government Publishing Office"
        )
        let doc = makeDocument(documentNumber: "42")

        let result = formatter.format(document: doc, volume: volume)

        #expect(result.hasPrefix("_Foreign Relations of the United States_, 1977–1980,"))
        #expect(result.contains("1977–1980, Volume XXXVIII, Part 1"))
    }

    // MARK: - Historical Series Variant

    @Test("Early-series title 'Papers Relating to...' is correctly italicized")
    func historicalSeriesTitle() {
        let volume = makeVolume(
            title: "Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, 1870",
            editors: [],
            publicationDate: "1871"
        )
        let doc = FRUSDocumentMetadata(documentId: "d1", documentNumber: nil, header: "Note", dateline: nil)

        let result = formatter.format(document: doc, volume: volume)

        #expect(result.hasPrefix("_Papers Relating to the Foreign Relations of the United States_"))
    }

    // MARK: - Publication Year Extraction

    @Test("Year is extracted from a range-style publicationDate string")
    func yearFromRange() {
        let year = FRUSVolumeMetadata.firstYear(in: "1967 to 1972")
        #expect(year == 1967)
    }

    @Test("Year is extracted from a plain year string")
    func yearFromPlain() {
        let year = FRUSVolumeMetadata.firstYear(in: "2010")
        #expect(year == 2010)
    }

    @Test("Publisher is GPO for pre-2014 year")
    func publisherPreGPORename() {
        let entry = VolumeManifestEntry(
            volumeId: "frus1969-76v01",
            filename: "frus1969-76v01.xml",
            subseries: "1969-76",
            title: "Foreign Relations of the United States, 1969–1976, Volume I, Test",
            dateRange: DateRange(earliest: nil, latest: nil),
            publicationDate: "1972",
            status: .published,
            editors: ["Test Editor"],
            generalEditor: nil,
            sizeBytes: 0,
            tags: []
        )
        let meta = FRUSVolumeMetadata(entry)
        #expect(meta.publisher == "Government Printing Office")
    }

    @Test("Publisher is USGPO for post-2014 year")
    func publisherPostGPORename() {
        let entry = VolumeManifestEntry(
            volumeId: "frus2020v01",
            filename: "frus2020v01.xml",
            subseries: "2020",
            title: "Foreign Relations of the United States, 2020, Volume I",
            dateRange: DateRange(earliest: nil, latest: nil),
            publicationDate: "2020",
            status: .published,
            editors: ["Test Editor"],
            generalEditor: nil,
            sizeBytes: 0,
            tags: []
        )
        let meta = FRUSVolumeMetadata(entry)
        #expect(meta.publisher == "United States Government Publishing Office")
    }

    @Test("Title whitespace is normalized from TEI multi-line format")
    func titleNormalization() {
        let entry = VolumeManifestEntry(
            volumeId: "frus1969-76v01",
            filename: "frus1969-76v01.xml",
            subseries: "1969-76",
            title: "Foreign Relations of the United States, 1969–1976, Volume I,\n                    Foundations of Foreign Policy, 1969–1972",
            dateRange: DateRange(earliest: nil, latest: nil),
            publicationDate: "1972",
            status: .published,
            editors: [],
            generalEditor: nil,
            sizeBytes: 0,
            tags: []
        )
        let meta = FRUSVolumeMetadata(entry)
        #expect(!meta.title.contains("\n"))
        #expect(!meta.title.contains("  "))
        #expect(meta.title == "Foreign Relations of the United States, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972")
    }
}

// MARK: - ChicagoCitationFormatterTests

/// Chicago's note, as the *Chicago Manual of Style*'s own answer on citing a FRUS document gives it (L43, decision
/// 161; *Chicago Manual of Style Online*, faq0443, 18th edition, 14.13 and 14.22): the document first, then "in" the
/// series and its general editor, "vol. N", the volume's title and editors, the publisher and year, "doc. N".
struct ChicagoCitationFormatterTests {

    private let formatter = ChicagoCitationFormatter()

    /// The FAQ's own example, `frus1969-76v21` d190, read from the manifest's values and the index's heading and
    /// dateline. From "in" on it is the FAQ's note character for character, with the publisher the FAQ reads from
    /// the volume's title page (the app's year rule would print the Publishing Office for 2014). Before "in", the
    /// FAQ names the correspondents in full ("Henry Kissinger to Richard Nixon, memorandum"); the note names them as
    /// the editors' heading does. The address the FAQ ends with is the caller's to add.
    @Test("The FAQ's example: the document first, then in the series, vol. 21, its title and editors, doc. 190")
    func faqExample() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1969–1976, Volume XXI, Chile, 1969–1973",
            editors: ["James McElveen", "James Siekmeier"], generalEditor: "Adam Howard", publicationDate: "2014")
        let document = makeDocument(
            documentNumber: "190",
            header: "190. Memorandum From the President’s Assistant for National Security Affairs (Kissinger) to President Nixon",
            dateline: "Washington, December 18, 1970.")

        #expect(formatter.format(document: document, volume: volume)
                == "The President’s Assistant for National Security Affairs (Kissinger) to President Nixon, memorandum, "
                + "Washington, December 18, 1970, in *Foreign Relations of the United States, 1969–1976*, ed. Adam Howard, "
                + "vol. 21, *Chile, 1969–1973*, ed. James McElveen and James Siekmeier (Government Printing Office, 2014), "
                + "doc. 190.")
    }

    /// The Long Telegram, `frus1946v06` d475: a heading that already names sender and recipient, a dateline with its
    /// hour and receipt left out, and a volume whose number ends its title.
    @Test("frus1946v06 d475: the heading as printed, the dateline to its date, vol. 6 and the volume's own title")
    func longTelegram() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1946, Eastern Europe, The Soviet Union, Volume VI",
            editors: ["Rogers P. Churchill", "William Slany"], generalEditor: "S. Everett Gleason",
            publicationDate: "1969")
        let document = makeDocument(
            documentNumber: "475", header: "The Chargé in the Soviet Union (Kennan) to the Secretary of State",
            dateline: "Moscow, February 22, 1946—9 p.m. [Received February 22—3:52 p.m.]")

        #expect(formatter.format(document: document, volume: volume)
                == "The Chargé in the Soviet Union (Kennan) to the Secretary of State, Moscow, February 22, 1946, in "
                + "*Foreign Relations of the United States, 1946*, ed. S. Everett Gleason, vol. 6, *Eastern Europe, The "
                + "Soviet Union*, ed. Rogers P. Churchill and William Slany (Government Printing Office, 1969), doc. 475.")
    }

    /// A document the volume does not number ends at the publication facts, and a heading with no dateline names the
    /// document alone: no locator is invented, and no id leaks into the note.
    @Test("An unnumbered editorial note ends at the publication facts and names no id")
    func editorialNote() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972",
            editors: ["Louis J. Smith", "David H. Herschler"], publicationDate: "1972")
        let document = FRUSDocumentMetadata(documentId: "edn-01", documentNumber: nil, header: "Editorial Note", dateline: nil)

        let result = formatter.format(document: document, volume: volume)

        #expect(!result.contains("doc."))
        #expect(!result.contains("edn-01"))
        #expect(result == "Editorial Note, in *Foreign Relations of the United States, 1969–1976*, vol. 1, *Foundations of "
                + "Foreign Policy, 1969–1972*, ed. Louis J. Smith and David H. Herschler (Government Printing Office, 1972).")
    }

    /// Where the caller has no heading for the document (its volume not indexed here), the note begins at the volume.
    @Test("With no heading, the note begins at the volume")
    func noHeading() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1981–1988, Volume XI, START I",
            editors: ["James Graham Wilson"], generalEditor: "Kathleen B. Rasmussen", publicationDate: "2021",
            publisher: "United States Government Publishing Office")
        let document = makeDocument(documentNumber: "1", header: "", dateline: nil)

        #expect(formatter.format(document: document, volume: volume)
                == "*Foreign Relations of the United States, 1981–1988*, ed. Kathleen B. Rasmussen, vol. 11, *START I*, "
                + "ed. James Graham Wilson (United States Government Publishing Office, 2021), doc. 1.")
    }

    /// A volume whose title names no volume number is a book of its own, cited whole. Until L54 every editor was named,
    /// the seven of `frus1937v01` among them, since neither source the owner checked answered "et al." (decision 161);
    /// the owner's answer of 2026-11-28, "et al. Is fine for four editors and up" (decision 258), names the first.
    @Test("A title with no volume number is cited whole; seven editors are the first and et al.")
    func bookAndManyEditors() {
        let book = makeVolume(
            title: "Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual Message of the President, December 7, 1874",
            editors: [], publicationDate: "1874")
        let letter = makeDocument(documentNumber: "2", header: "Mr. Campbell to Mr. Fish.",
                                  dateline: "United States Northern Boundary Commission, Washington, December 2, 1873.")
        #expect(formatter.format(document: letter, volume: book)
                == "Mr. Campbell to Mr. Fish, United States Northern Boundary Commission, Washington, December 2, 1873, in "
                + "*Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual "
                + "Message of the President, December 7, 1874* (Government Printing Office, 1874), doc. 2.")

        let seven = makeVolume(
            title: "Foreign Relations of the United States, Diplomatic Papers, 1937, General, Volume I",
            editors: ["Matilda F. Axton", "Rogers P. Churchill", "N. O. Sappington", "John G. Reid",
                      "Francis C. Prescott", "Louis E. Gates", "Shirley L. Phillips"],
            generalEditor: "Gustave A. Nuermberger", publicationDate: "1954")
        #expect(formatter.format(document: makeDocument(header: "", dateline: nil), volume: seven)
                == "*Foreign Relations of the United States, Diplomatic Papers, 1937*, ed. Gustave A. Nuermberger, vol. 1, "
                + "*General*, ed. Matilda F. Axton et al. (Government Printing Office, 1954), doc. 1.")
    }
}

// MARK: - A volume's entry (L54)

/// A volume cited once, as a collection's Bibliography lists it (L54; the Collections design's A10): Chicago's and
/// Turabian's bibliography entry, the *Chicago Manual of Style*'s answer on citing FRUS (faq0443, 18th edition; decision
/// 161's desk check, the volume's entry), and History at State's citation with no document.
struct VolumeEntryTests {

    /// The FAQ's own volume, `frus1969-76v21`: the general editor first, inverted, then the series with its years, "Vol.
    /// 21", the volume's title and its editors, and the publisher and year. From the general editor on it is the FAQ's
    /// entry but for the publisher, which the app reads from the year (the FAQ's is the title page's), and the address,
    /// which the caller adds.
    @Test("The FAQ's volume: the general editor inverted, the series, Vol. 21, its title and editors, the publisher")
    func faqVolume() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1969–1976, Volume XXI, Chile, 1969–1973",
            editors: ["James McElveen", "James Siekmeier"], generalEditor: "Adam Howard", publicationDate: "2014",
            publicationPlace: "Washington, D.C.")
        #expect(ChicagoCitationFormatter().formatVolume(volume)
                == "Howard, Adam, ed. *Foreign Relations of the United States, 1969–1976*. Vol. 21, *Chile, 1969–1973*, "
                + "edited by James McElveen and James Siekmeier. Government Printing Office, 2014.")
        #expect(TurabianCitationFormatter().formatVolume(volume)
                == "Howard, Adam, ed. *Foreign Relations of the United States, 1969–1976*. Vol. 21, *Chile, 1969–1973*, "
                + "edited by James McElveen and James Siekmeier. Washington, D.C.: Government Printing Office, 2014.")
    }

    /// History at State's volume is its citation of a document with no number, which ends after the publication facts.
    @Test("History at State's volume is the citation with no document")
    func historyAtStateVolume() throws {
        let entry = try #require(testManifestEntries().first { $0.volumeId == "frus1946v06" })
        let volume = FRUSVolumeMetadata(entry)
        let formatter = HistoryAtStateCitationFormatter()
        #expect(formatter.formatVolume(volume)
                == "_Foreign Relations of the United States_, 1946, Eastern Europe, The Soviet Union, Volume VI, eds. "
                + "Rogers P. Churchill and William Slany (Washington, D.C.: Government Printing Office, 1969).")
        #expect(formatter.formatVolume(volume) == formatter.format(
            document: FRUSDocumentMetadata(documentId: "d475", documentNumber: nil, header: "", dateline: nil),
            volume: volume))
    }

    /// A title with no volume number is a book of its own, and its editors stand in a sentence of their own; a volume
    /// with no general editor begins at its title; every editor is named, the seven of `frus1937v01` among them.
    @Test("A book and its editors' sentence; no general editor; seven editors, each named")
    func booksAndEditors() {
        let book = makeVolume(
            title: "Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual Message of the President, December 7, 1874",
            editors: [], publicationDate: "1874")
        #expect(ChicagoCitationFormatter().formatVolume(book)
                == "*Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the "
                + "Annual Message of the President, December 7, 1874*. Government Printing Office, 1874.")
        let edited = makeVolume(title: "Foreign Relations of the United States, 1894, Appendix I",
                                editors: ["One Editor"], publicationDate: "1895")
        #expect(ChicagoCitationFormatter().formatVolume(edited)
                == "*Foreign Relations of the United States, 1894, Appendix I*. Edited by One Editor. Government Printing "
                + "Office, 1895.")
        let seven = makeVolume(
            title: "Foreign Relations of the United States, Diplomatic Papers, 1937, General, Volume I",
            editors: ["Matilda F. Axton", "Rogers P. Churchill", "N. O. Sappington", "John G. Reid",
                      "Francis C. Prescott", "Louis E. Gates", "Shirley L. Phillips"],
            generalEditor: "Gustave A. Nuermberger", publicationDate: "1954")
        #expect(ChicagoCitationFormatter().formatVolume(seven)
                == "Nuermberger, Gustave A., ed. *Foreign Relations of the United States, Diplomatic Papers, 1937*. Vol. 1, "
                + "*General*, edited by Matilda F. Axton, Rogers P. Churchill, N. O. Sappington, John G. Reid, Francis C. "
                + "Prescott, Louis E. Gates, and Shirley L. Phillips. Government Printing Office, 1954.")
    }

    /// The general editor is inverted at the last name, a suffix kept after the given names; a name the manifest already
    /// writes inverted, as it does once (`Glennon, John P.`), is left as it is.
    @Test("The general editor inverted", arguments: [
        ("S. Everett Gleason", "Gleason, S. Everett"), ("J.S. Beddie", "Beddie, J.S."),
        ("Glennon, John P.", "Glennon, John P."), ("John Doe Jr.", "Doe, John, Jr."), ("Aandahl", "Aandahl"),
    ])
    func invertedGeneralEditor(name: String, inverted: String) {
        #expect(FRUSVolumeEntry.invertedName(name) == inverted)
    }

    /// Every volume of the manifest has an entry in each style, which ends in one period and opens its italics as often
    /// as it closes them.
    @Test("Every manifest volume has an entry in each style, one period at its end, its italics balanced",
          arguments: CitationStyle.allCases)
    func everyVolume(style: CitationStyle) throws {
        let formatter = style.makeFormatter()
        for entry in try testManifestEntries() {
            let text = formatter.formatVolume(FRUSVolumeMetadata(entry))
            #expect(text.hasSuffix(".") && !text.hasSuffix(".."), "\(entry.volumeId): \(text)")
            #expect(text.filter { $0 == "*" }.count % 2 == 0 && text.filter { $0 == "_" }.count % 2 == 0,
                    "\(entry.volumeId): \(text)")
        }
    }
}

// MARK: - A note's editors (L54)

/// A note's editors, as the owner answered on 2026-11-28: "et al. Is fine for four editors and up". From four editors a
/// Chicago or Turabian note names the first and "et al.", as CMOS shortens a note's long list of authors; with three or
/// fewer it names every one. A bibliography's entry keeps every name, and History at State, BibTeX, RIS and Zotero
/// every editor.
struct NoteEditorsTests {

    /// `frus1937v01`'s seven editors and one of four, each volume's note in Chicago and Turabian.
    @Test("From four editors, a Chicago or Turabian note names the first and et al.")
    func fourAndUp() {
        let seven = makeVolume(
            title: "Foreign Relations of the United States, Diplomatic Papers, 1937, General, Volume I",
            editors: ["Matilda F. Axton", "Rogers P. Churchill", "N. O. Sappington", "John G. Reid",
                      "Francis C. Prescott", "Louis E. Gates", "Shirley L. Phillips"],
            generalEditor: "Gustave A. Nuermberger", publicationDate: "1954", publicationPlace: "Washington, D.C.")
        let document = makeDocument(header: "", dateline: nil)
        #expect(ChicagoCitationFormatter().format(document: document, volume: seven)
                == "*Foreign Relations of the United States, Diplomatic Papers, 1937*, ed. Gustave A. Nuermberger, vol. 1, "
                + "*General*, ed. Matilda F. Axton et al. (Government Printing Office, 1954), doc. 1.")
        #expect(TurabianCitationFormatter().format(document: document, volume: seven)
                == "*Foreign Relations of the United States, Diplomatic Papers, 1937*, ed. Gustave A. Nuermberger, vol. 1, "
                + "*General*, ed. Matilda F. Axton et al. (Washington, D.C.: Government Printing Office, 1954), doc. 1.")
        let four = makeVolume(title: "Foreign Relations of the United States, 1946, Volume III",
                              editors: ["One", "Two", "Three", "Four"], publicationDate: "1969")
        #expect(ChicagoCitationFormatter().format(document: document, volume: four).contains("ed. One et al. ("))
    }

    /// Three editors are each named, as before; a bibliography's entry names all seven.
    @Test("Three editors are each named, and a bibliography's entry names every editor")
    func threeAndTheEntry() {
        let three = makeVolume(title: "Foreign Relations of the United States, 1961–1963, Volume XI, Cuban Missile Crisis and Aftermath",
                               editors: ["Edward C. Keefer", "Charles S. Sampson", "Louis J. Smith"], publicationDate: "1996")
        #expect(ChicagoCitationFormatter().format(document: makeDocument(header: "", dateline: nil), volume: three)
                .contains("ed. Edward C. Keefer, Charles S. Sampson, and Louis J. Smith ("))
        let seven = makeVolume(
            title: "Foreign Relations of the United States, Diplomatic Papers, 1937, General, Volume I",
            editors: ["Matilda F. Axton", "Rogers P. Churchill", "N. O. Sappington", "John G. Reid",
                      "Francis C. Prescott", "Louis E. Gates", "Shirley L. Phillips"], publicationDate: "1954")
        #expect(ChicagoCitationFormatter().formatVolume(seven).contains("and Shirley L. Phillips."))
    }

    /// Over the manifest, the notes of the 97 volumes with four editors or more name their first and "et al.", 32 of
    /// four, 17 of five, 13 of six and the 35 of seven to nine L43 counted; History at State names every editor of each.
    @Test("97 of the manifest's 553 volumes have four editors or more, and only their notes shorten the list")
    func overTheManifest() throws {
        let entries = try testManifestEntries()
        let document = makeDocument(header: "", dateline: nil)
        let many = entries.filter { $0.editors.count >= 4 }
        #expect(entries.count == 553 && many.count == 97)
        for style in [CitationStyle.chicago, .turabian] {
            let shortened = entries.filter {
                style.makeFormatter().format(document: document, volume: FRUSVolumeMetadata($0)).contains(" et al. (")
            }
            #expect(shortened.map(\.volumeId) == many.map(\.volumeId), "\(style)")
        }
        #expect(!entries.contains {
            HistoryAtStateCitationFormatter().format(document: document, volume: FRUSVolumeMetadata($0)).contains("et al.")
        })
    }
}

// MARK: - TurabianCitationFormatterTests

/// Turabian's note: Chicago's, with the place of publication, which Turabian's 9th edition keeps and Chicago's 18th
/// leaves out (L43, decision 161, from Turabian's own quick guide).
struct TurabianCitationFormatterTests {

    private let formatter = TurabianCitationFormatter()

    @Test("Turabian's note is Chicago's with the place of publication")
    func longTelegram() {
        let volume = makeVolume(
            title: "Foreign Relations of the United States, 1946, Eastern Europe, The Soviet Union, Volume VI",
            editors: ["Rogers P. Churchill", "William Slany"], generalEditor: "S. Everett Gleason",
            publicationDate: "1969", publicationPlace: "Washington, D.C.")
        let document = makeDocument(
            documentNumber: "475", header: "The Chargé in the Soviet Union (Kennan) to the Secretary of State",
            dateline: "Moscow, February 22, 1946—9 p.m. [Received February 22—3:52 p.m.]")

        let turabian = formatter.format(document: document, volume: volume)
        #expect(turabian
                == "The Chargé in the Soviet Union (Kennan) to the Secretary of State, Moscow, February 22, 1946, in "
                + "*Foreign Relations of the United States, 1946*, ed. S. Everett Gleason, vol. 6, *Eastern Europe, The "
                + "Soviet Union*, ed. Rogers P. Churchill and William Slany (Washington, D.C.: Government Printing Office, "
                + "1969), doc. 475.")
        #expect(turabian == ChicagoCitationFormatter().format(document: document, volume: volume)
                .replacingOccurrences(of: "(Government", with: "(Washington, D.C.: Government"))
    }

    /// The *See also* line takes one period off each citation and joins them with "; " (#1392). Turabian's
    /// bibliography-shaped form ran three sentences into each other there (the desk check's §7); a note joins cleanly.
    @Test("Two Turabian notes join on one See also line with no sentence run into another")
    func joinsCleanly() {
        let volume = makeVolume(title: "Foreign Relations of the United States, 1946, Eastern Europe, The Soviet Union, Volume VI",
                                editors: ["Rogers P. Churchill"], publicationDate: "1969")
        let joined = ["473", "475"].map { formatter.format(document: makeDocument(documentNumber: $0, header: "", dateline: nil),
                                                           volume: volume) }
            .map(CitationPunctuation.withoutTerminalPeriod).joined(separator: "; ") + "."
        #expect(joined.contains("doc. 473; *Foreign Relations of the United States, 1946*"), "\(joined)")
        #expect(!joined.contains("1969). "), "\(joined)")
        #expect(joined.hasSuffix("doc. 475."))
    }
}

// MARK: - FRUSVolumeTitleTests

/// How a note divides a volume's title (L43): the series with its years, the volume's number in arabic figures with
/// its part, and the volume's own title.
struct FRUSVolumeTitleTests {

    /// Real titles of every shape, each divided as the TEI's own title statement divides it, but for the series,
    /// which takes the years the TEI keeps in the complete title alone.
    @Test("Real titles divide into series, volume number, part and volume title",
          arguments: [
            ("Foreign Relations of the United States, 1969–1976, Volume XXI, Chile, 1969–1973",
             "Foreign Relations of the United States, 1969–1976", "vol. 21", "Chile, 1969–1973"),
            ("Foreign Relations of the United States, 1946, Eastern Europe, The Soviet Union, Volume VI",
             "Foreign Relations of the United States, 1946", "vol. 6", "Eastern Europe, The Soviet Union"),
            ("Foreign Relations of the United States, Diplomatic Papers, The Conference of Berlin (The Potsdam Conference), 1945, Volume II",
             "Foreign Relations of the United States, Diplomatic Papers", "vol. 2",
             "The Conference of Berlin (The Potsdam Conference), 1945"),
            ("Foreign Relations of the United States, 1969–1976, Volume XIX, Part 1, Korea, 1969–1972",
             "Foreign Relations of the United States, 1969–1976", "vol. 19, pt. 1", "Korea, 1969–1972"),
            ("Foreign Relations of the United States, 1969–1976, Volume E–1, Documents on Global Issues, 1969–1972",
             "Foreign Relations of the United States, 1969–1976", "vol. E–1", "Documents on Global Issues, 1969–1972"),
            ("Foreign Relations of the United States, 1961–1963, Volumes VII, VIII, IX, Arms Control; National Security Policy; Foreign Economic Policy",
             "Foreign Relations of the United States, 1961–1963", "vols. 7, 8, 9",
             "Arms Control; National Security Policy; Foreign Economic Policy"),
            ("Foreign Relations of the United States, 1955–1957, Volume III, Microfiche Supplement, China",
             "Foreign Relations of the United States, 1955–1957", "vol. 3, Microfiche Supplement", "China"),
            ("Foreign Relations of the United States, 1961–1963, Volume XXIII: Southeast Asia",
             "Foreign Relations of the United States, 1961–1963", "vol. 23", "Southeast Asia"),
            ("Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual Message of the President, December 1, 1873, Part I, General Correspondence; and Papers Relating to Naturalization and Expatriation, Volume I",
             "Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual Message of the President, December 1, 1873",
             "pt. 1, vol. 1", "General Correspondence; and Papers Relating to Naturalization and Expatriation"),
          ] as [(String, String, String, String)])
    func divides(title: String, series: String, locator: String, volumeTitle: String) {
        let divided = FRUSVolumeTitle(title: title)
        #expect(divided.series == series)
        #expect(divided.locator == locator)
        #expect(divided.volumeTitle == volumeTitle)
    }

    /// A title with no volume number is a book, cited whole, with its part where it ends in one.
    @Test("A title with no volume number is a book, with its part")
    func books() {
        let parts = FRUSVolumeTitle(title: "Papers Relating to Foreign Affairs, Accompanying the Annual Message of the President to the First Session Thirty-eighth Congress, Part I")
        #expect(parts.series == "Papers Relating to Foreign Affairs, Accompanying the Annual Message of the President to the First Session Thirty-eighth Congress")
        #expect(parts.locator == "pt. 1")
        #expect(parts.volumeTitle == nil)
        let whole = FRUSVolumeTitle(title: "Message of the President of the United States to the Two Houses of Congress, at the Commencement of the Second Session of the Thirty-seventh Congress")
        #expect(whole.series.hasPrefix("Message of the President"))
        #expect(whole.locator == nil)
        #expect(whole.volumeTitle == nil)
    }

    /// Every title the manifest carries divides, its series the title's own opening words, and the counts are the
    /// ones measured when the rule was written (2026-11-27), against the TEI's own parts for each volume: a change to
    /// the rule or to the manifest's titles moves them, and the type's note should then be measured again.
    @Test("Every manifest title divides, with the counts measured against the TEI")
    func everyManifestTitle() throws {
        let titles = try testManifestEntries().map { $0.title.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
        let divided = titles.map(FRUSVolumeTitle.init(title:))
        for (title, parts) in zip(titles, divided) {
            #expect(title.hasPrefix(parts.series), "\(title)")
        }
        #expect(titles.count == 553)
        #expect(divided.count { $0.volumeNumber != nil } == 456)
        #expect(divided.count { $0.volumeTitle != nil } == 420)
        #expect(divided.count { $0.part != nil } == 97)
        #expect(divided.count { $0.isSeveralVolumes } == 2)
        #expect(divided.count { $0.isMicroficheSupplement } == 4)
    }
}

// MARK: - FRUSShortCitationTests

/// The short form (L49): *FRUS*, the years and the volume's number, then the document's, written in the collection's
/// style, with what the volume's own title names it by where those do not tell it apart, so that it names one volume
/// for each of the manifest's 553.
struct FRUSShortCitationTests {

    /// The manifest's entry for `volumeId`.
    private static func entry(_ volumeId: String, in entries: [VolumeManifestEntry]) throws -> VolumeManifestEntry {
        try #require(entries.first { $0.volumeId == volumeId }, "\(volumeId) is not in the manifest")
    }

    /// The owner's example, the Long Telegram: "vol. VI" in History at State, "vol. 6" in Chicago and Turabian, each
    /// style's italics as its full citation marks them.
    @Test("frus1946v06 d475: FRUS, 1946, vol. VI, doc. 475, in each style")
    func ownersExample() throws {
        let short = FRUSShortCitation(try Self.entry("frus1946v06", in: testManifestEntries()))
        #expect(short.citation(documentNumber: "475", in: .historyAtState) == "_FRUS_, 1946, vol. VI, doc. 475.")
        #expect(short.citation(documentNumber: "475", in: .chicago) == "*FRUS*, 1946, vol. 6, doc. 475.")
        #expect(short.citation(documentNumber: "475", in: .turabian) == "*FRUS*, 1946, vol. 6, doc. 475.")
    }

    /// The rule's test (the plan's brief for L49): over every volume the manifest carries, in each style, no two
    /// volumes share a short form. A failure names each form two volumes share, with the volumes.
    @Test("Every volume of the manifest has a short form of its own, in each style", arguments: CitationStyle.allCases)
    func namesOneVolumeEach(style: CitationStyle) throws {
        let entries = try testManifestEntries()
        let forms = Dictionary(grouping: entries) { FRUSShortCitation($0).volume(in: style) }
            .mapValues { $0.map { $0.volumeId } }
        let shared = forms.filter { $0.value.count > 1 }.sorted { $0.key < $1.key }
        #expect(entries.count == 553)
        #expect(shared.isEmpty, """
            \(shared.reduce(0) { $0 + $1.value.count }) volumes in \(shared.count) groups share a form:
            \(shared.map { "\($0.key): \($0.value.joined(separator: ", "))" }.joined(separator: "\n"))
            """)
    }

    /// Each kind of volume the rule names apart, read from the manifest's own entries: the topic before the years, a
    /// run of its own, a volume with no number, an appendix, a supplement, the annual volumes, parts before and after
    /// their number, microfiche supplements. History at State keeps the volume's numerals, Chicago gives the volume's
    /// and the part's in arabic figures, and an appendix's or a supplement's number is the volume's own in both.
    @Test("Each kind of volume is named as its title and the volumes' own citations name it",
          arguments: [
            ("frus1919Parisv03", "_FRUS_, The Paris Peace Conference, 1919, vol. III",
             "*FRUS*, The Paris Peace Conference, 1919, vol. 3"),
            ("frus1945Berlinv02", "_FRUS_, The Conference of Berlin (The Potsdam Conference), 1945, vol. II",
             "*FRUS*, The Conference of Berlin (The Potsdam Conference), 1945, vol. 2"),
            ("frus1931-41v01", "_FRUS_, Japan, 1931–1941, vol. I", "*FRUS*, Japan, 1931–1941, vol. 1"),
            ("frus1914-20v02", "_FRUS_, The Lansing Papers, 1914–1920, vol. II",
             "*FRUS*, The Lansing Papers, 1914–1920, vol. 2"),
            ("frus1933-39", "_FRUS_, The Soviet Union, 1933–1939", "*FRUS*, The Soviet Union, 1933–1939"),
            ("frus1941-43", "_FRUS_, The Conferences at Washington, 1941–1942, and Casablanca, 1943",
             "*FRUS*, The Conferences at Washington, 1941–1942, and Casablanca, 1943"),
            ("frus1918Russiav01", "_FRUS_, 1918, Russia, vol. I", "*FRUS*, 1918, Russia, vol. 1"),
            ("frus1917Supp02v01", "_FRUS_, 1917, Supplement 2, vol. I", "*FRUS*, 1917, Supplement 2, vol. 1"),
            ("frus1918Supp01v02", "_FRUS_, 1918, Supplement 1, vol. II", "*FRUS*, 1918, Supplement 1, vol. 2"),
            ("frus1917Supp01v01", "_FRUS_, 1917, Supplement 1", "*FRUS*, 1917, Supplement 1"),
            ("frus1914Supp", "_FRUS_, 1914, Supplement", "*FRUS*, 1914, Supplement"),
            ("frus1918Supp02", "_FRUS_, 1918, Supplement 2", "*FRUS*, 1918, Supplement 2"),
            ("frus1918", "_FRUS_, 1918", "*FRUS*, 1918"),
            ("frus1919Russia", "_FRUS_, 1919, Russia", "*FRUS*, 1919, Russia"),
            ("frus1894Nicaragua", "_FRUS_, 1894, Nicaragua (Mosquito Territory)",
             "*FRUS*, 1894, Nicaragua (Mosquito Territory)"),
            ("frus1945-50Intel", "_FRUS_, 1945–1950, Emergence of the Intelligence Establishment",
             "*FRUS*, 1945–1950, Emergence of the Intelligence Establishment"),
            ("frus1917-72PubDip", "_FRUS_, 1917–1972, Public Diplomacy, World War I",
             "*FRUS*, 1917–1972, Public Diplomacy, World War I"),
            ("frus1917-72PubDipv06", "_FRUS_, 1917–1972, vol. VI", "*FRUS*, 1917–1972, vol. 6"),
            ("frus1894app1", "_FRUS_, 1894, Appendix I", "*FRUS*, 1894, Appendix I"),
            ("frus1894app2", "_FRUS_, 1894, Appendix II", "*FRUS*, 1894, Appendix II"),
            ("frus1877app", "_FRUS_, 1877, Appendix", "*FRUS*, 1877, Appendix"),
            ("frus1901China", "_FRUS_, 1901, Appendix", "*FRUS*, 1901, Appendix"),
            ("frus1861", "_FRUS_, 1861", "*FRUS*, 1861"),
            ("frus1887", "_FRUS_, 1887", "*FRUS*, 1887"),
            ("frus1894", "_FRUS_, 1894", "*FRUS*, 1894"),
            ("frus1863p2", "_FRUS_, 1863, pt. II", "*FRUS*, 1863, pt. 2"),
            ("frus1865p4", "_FRUS_, 1865, pt. IV", "*FRUS*, 1865, pt. 4"),
            ("frus1872p2v3", "_FRUS_, 1872, pt. II, vol. III", "*FRUS*, 1872, pt. 2, vol. 3"),
            ("frus1873p1v1", "_FRUS_, 1873, pt. I, vol. I", "*FRUS*, 1873, pt. 1, vol. 1"),
            ("frus1875v02", "_FRUS_, 1875, vol. II", "*FRUS*, 1875, vol. 2"),
            ("frus1955-57v23p2", "_FRUS_, 1955–1957, vol. XXIII, pt. 2", "*FRUS*, 1955–1957, vol. 23, pt. 2"),
            ("frus1969-76ve05p1", "_FRUS_, 1969–1976, vol. E–5, pt. 1", "*FRUS*, 1969–1976, vol. E–5, pt. 1"),
            ("frus1958-60v10p1", "_FRUS_, 1958–1960, vol. X, pt. 1", "*FRUS*, 1958–1960, vol. 10, pt. 1"),
            ("frus1955-57v03mSupp", "_FRUS_, 1955–1957, vol. III, Microfiche Supplement",
             "*FRUS*, 1955–1957, vol. 3, Microfiche Supplement"),
            ("frus1961-63v07-09mSupp", "_FRUS_, 1961–1963, vols. VII, VIII, IX, Microfiche Supplement",
             "*FRUS*, 1961–1963, vols. 7, 8, 9, Microfiche Supplement"),
            ("frus1961-63v10-12mSupp", "_FRUS_, 1961–1963, vols. X/XI/XII, Microfiche Supplement",
             "*FRUS*, 1961–1963, vols. 10/11/12, Microfiche Supplement"),
          ] as [(String, String, String)])
    func namesEachKind(volumeId: String, historyAtState: String, chicago: String) throws {
        let short = FRUSShortCitation(try Self.entry(volumeId, in: testManifestEntries()))
        #expect(short.volume(in: .historyAtState) == historyAtState)
        #expect(short.volume(in: .chicago) == chicago)
        #expect(short.volume(in: .turabian) == chicago)
    }

    /// The manifest holds two first editions beside their second (the plan's third review), and one second edition
    /// whose first it does not hold: each second edition's form names it, as its title ends.
    @Test("A second edition is named, so it is told from its first")
    func namesTheEdition() throws {
        let entries = try testManifestEntries()
        func form(_ volumeId: String) throws -> String {
            FRUSShortCitation(try Self.entry(volumeId, in: entries)).volume(in: .historyAtState)
        }
        #expect(try form("frus1951-54Iran") == "_FRUS_, 1952–1954, Iran, 1951–1954")
        #expect(try form("frus1951-54IranEd2") == "_FRUS_, 1952–1954, Iran, 1951–1954, Second Edition")
        #expect(try form("frus1969-76ve15p2") == "_FRUS_, 1969–1976, vol. E–15, pt. 2")
        #expect(try form("frus1969-76ve15p2Ed2") == "_FRUS_, 1969–1976, vol. E–15, pt. 2, Second, Revised Edition")
        #expect(try form("frus1977-80v09Ed2") == "_FRUS_, 1977–1980, vol. IX, Second, Revised Edition")
    }

    /// Volume Connections drew 57 volumes that others cite and the catalogue doesn't list, each by its file's name (#2439). Each is named
    /// by its id now, in the form its title would give: over the volumes of 1958 and later that the catalogue does list, as the 57
    /// are, the two readings agree but for one, whose title joins its three volumes with slashes.
    @Test("A volume the catalog doesn't list is named from its id, as its title would name it (#2439)")
    func namesAVolumeFromItsId() throws {
        let names = ["frus1981-88v12": "FRUS, 1981–1988, vol. XII", "frus1981-88v47p2": "FRUS, 1981–1988, vol. XLVII, pt. 2",
                     "frus1989-92v04": "FRUS, 1989–1992, vol. IV", "frus1993-00v20": "FRUS, 1993–2000, vol. XX",
                     "frus1958-60v11mSupp": "FRUS, 1958–1960, vol. XI, Microfiche Supplement",
                     "frus1958-60v15-16mSupp1": "FRUS, 1958–1960, vols. XV, XVI, Microfiche Supplement 1",
                     "frus1961-63v17-21mSupp": "FRUS, 1961–1963, vols. XVII, XVIII, XIX, XX, XXI, Microfiche Supplement"]
        for (id, name) in names { #expect(FRUSShortCitation.name(readFrom: id) == name) }
        let later = try testManifestEntries().filter { $0.subseries.prefix(4) >= "1958" }
        var read = 0, apart: [String] = []
        for entry in later {
            guard let name = FRUSShortCitation.name(readFrom: entry.volumeId) else { continue }
            read += 1
            if name != FRUSShortCitation(entry).volume(in: .historyAtState).replacingOccurrences(of: "_", with: "") { apart.append(entry.volumeId) }
        }
        #expect(read > 100, "read \(read) of \(later.count)")
        #expect(apart == ["frus1961-63v10-12mSupp"], "\(apart)")
    }

    @Test("An id that says less than its volume's title would, or no FRUS volume's, is read as no name", arguments: [
        "frus1969-76ve05p1", "frus1894app2", "frus1951-54IranEd2", "frus1977-80v09Ed2", "frus1917-72PubDipv06", "frus1919Parisv03",
        "frus1958-60v16-15mSupp", "frus1958-60v00", "frus1958-60v01-30", "frus1958-60v", "frus58v01", "my-own-volume", "",
    ])
    func namesNoOtherId(id: String) {
        #expect(FRUSShortCitation.name(readFrom: id) == nil)
    }

    /// A document the volume does not number (the Potsdam volume's 217) is named by its volume alone, ending in the
    /// period every citation ends in, and no id stands in for its number.
    @Test("An unnumbered document is named by its volume alone")
    func unnumberedDocument() throws {
        let short = FRUSShortCitation(try Self.entry("frus1945Berlinv02", in: testManifestEntries()))
        let number = CitableDocumentNumber.resolve(printed: "[Unnumbered document following Document 710 (#1)]",
                                                   documentId: "d710a-1")
        #expect(number == nil)
        #expect(short.citation(documentNumber: number, in: .historyAtState)
                == "_FRUS_, The Conference of Berlin (The Potsdam Conference), 1945, vol. II.")
        #expect(short.citation(documentNumber: number, in: .turabian)
                == "*FRUS*, The Conference of Berlin (The Potsdam Conference), 1945, vol. 2.")
    }

    /// Every word the form prints is the volume's own: each of its names is in the volume's title, but for the year an
    /// annual volume of the 1860s takes from its subseries (18 volumes) and the two appendices the id names (one
    /// each), and "Microfiche Supplement" is in the title but for the one volume whose id alone says so. A sweep that
    /// counts what it skips, so that a parse that let a stray word through, or read a year from nowhere, fails here.
    @Test("Every word the form prints is the volume's own")
    func printsNoWordOfItsOwn() throws {
        var fromSubseries = 0
        var fromId: [String] = []
        var microficheFromId = 0
        var walked = 0
        for entry in try testManifestEntries() {
            let short = FRUSShortCitation(entry)
            walked += 1
            for name in short.names where !entry.title.contains(name) {
                if name == FRUSShortCitation.years(fromSubseries: entry.subseries) {
                    fromSubseries += 1
                } else {
                    fromId.append("\(entry.volumeId): \(name)")
                }
            }
            if short.isMicroficheSupplement, !entry.title.contains("Microfiche Supplement") { microficheFromId += 1 }
        }
        #expect(walked == 553)
        #expect(fromSubseries == 18)
        #expect(fromId.sorted() == ["frus1877app: Appendix", "frus1894app2: Appendix II"])
        #expect(microficheFromId == 1)
    }

    /// The figures the type's note gives, as measured when the rule was written (2026-11-28): the design's form names
    /// more than one volume for 132 volumes in 60 groups, and the rule's forms run to 72 characters, median 26, in
    /// History at State (71 and 25 in Chicago and Turabian). A change to the rule or to the manifest moves them, and
    /// the note should then be measured again.
    @Test("The note's figures: the design's form shared 132 volumes in 60 groups; the forms run to 72, median 26")
    func notesFigures() throws {
        let entries = try testManifestEntries()
        // The design's form, as the first commit of the row wrote it: the title's years, else the subseries', and the
        // volume's number.
        let designs = Dictionary(grouping: entries) { entry -> String in
            let text = entry.title
            let rest = FRUSVolumeTitle.seriesNames.first { text.hasPrefix($0) }.map { String(text.dropFirst($0.count)) }
                ?? ""
            let years = FRUSVolumeTitle.match(FRUSVolumeTitle.leadingYears, in: rest).map { String(rest[$0.group]) }
                ?? FRUSShortCitation.years(fromSubseries: entry.subseries)
            return [years, FRUSShortCitation(entry).volumeNumber?.printed].compactMap { $0 }.joined(separator: ", vol. ")
        }.filter { $0.value.count > 1 }
        #expect(designs.reduce(0) { $0 + $1.value.count } == 132)
        #expect(designs.count == 60)
        let figures: [(CitationStyle, Int, Int)] = [(.historyAtState, 72, 26), (.chicago, 71, 25)]
        for (style, longest, median) in figures {
            let lengths = entries.map { FRUSShortCitation($0).volume(in: style).count }.sorted()
            #expect(lengths.last == longest, "\(style)")
            #expect(lengths[lengths.count / 2] == median, "\(style)")
        }
    }
}

// MARK: - A full citation names its volume (L104)

/// A full citation names the volume it cites, in every style and in every record the app writes (L104, #2076). Three
/// volumes' complete titles say less than the volumes do:
/// - `frus1877app`'s title is `frus1877`'s, word for word;
/// - `frus1894app2`'s is "Foreign Relations of the United States, 1894" alone;
/// - `frus1961-63v07-09mSupp`'s does not say that it is a microfiche supplement.
///
/// Until L104 every citation read those titles as they stand, so a document of the 1877 appendix was cited as the 1877
/// volume's document of the same number, but for its heading, and the other two named no appendix and no supplement.
///
/// Six complete titles also leave out the volume's own title, which their TEI holds apart (`<title type="volume">`):
/// `frus1894app2`'s "Affairs in Hawaii", and "Papers Relating to the Treaty of Washington" for `frus1872p2v1` to
/// `frus1872p2v5`. Since L104 their citations name it (the owner's answer 209).
struct FullCitationNamesItsVolumeTests {

    /// Each form that names `entry` in a citation of its document 5: the History at State, Chicago and Turabian notes,
    /// with no heading, since a heading names the document and not the volume; each style's entry for the volume in a
    /// bibliography; and the volume's title in a BibTeX, RIS and Zotero record.
    private static func forms(of entry: VolumeManifestEntry) -> [(name: String, text: String)] {
        let volume = FRUSVolumeMetadata(entry)
        let document = FRUSDocumentMetadata(documentId: "d5", documentNumber: "5", header: "", dateline: nil)
        var forms: [(name: String, text: String)] = CitationStyle.allCases.flatMap {
            style -> [(name: String, text: String)] in
            let formatter = style.makeFormatter()
            return [(name: "\(style.rawValue) note", text: formatter.format(document: document, volume: volume)),
                    (name: "\(style.rawValue) entry", text: formatter.formatVolume(volume))]
        }
        let url = FRUSCanonicalURL.string(volumeId: entry.volumeId, documentId: "d5")
        let bibtex = BibtexExporter().export(volumeId: entry.volumeId, document: document, volume: volume, year: "1",
                                             url: url)
        forms.append((name: "BibTeX booktitle", text: field("  booktitle = {", in: bibtex, closing: "},")))
        let ris = RISExporter().export(document: document, volume: volume, year: "1", url: url)
        forms.append((name: "RIS T2", text: field("T2  - ", in: ris, closing: "")))
        let item = ZoteroJSONExporter.makeItem(document: document, volume: volume, year: "1", url: url,
                                               isEditorialNote: false)
        forms.append((name: "Zotero bookTitle", text: item.bookTitle ?? ""))
        return forms
    }

    /// The value of the line of `record` that opens with `opening`, without `closing`; empty when no line does.
    private static func field(_ opening: String, in record: String, closing: String) -> String {
        guard let line = record.split(separator: "\n").first(where: { $0.hasPrefix(opening) }) else { return "" }
        let value = line.dropFirst(opening.count)
        return String(closing.isEmpty || !value.hasSuffix(closing) ? value : value.dropLast(closing.count))
    }

    /// The rule's test, as the short form's is (`FRUSShortCitationTests.namesOneVolumeEach`): over the manifest's 553
    /// volumes, no two share a citation in any of the nine forms. Until L104 `frus1877` and `frus1877app` shared each one.
    @Test("No two volumes of the manifest share a full citation, in any style or record")
    func noTwoVolumesShareACitation() throws {
        let entries = try testManifestEntries()
        let cited = entries.map { (volumeId: $0.volumeId, forms: Self.forms(of: $0)) }
        #expect(entries.count == 553)
        #expect(cited.allSatisfy { $0.forms.count == 9 })
        for index in 0..<9 {
            let shared = Dictionary(grouping: cited) { $0.forms[index].text }
                .filter { $0.value.count > 1 }
                .map { $0.value.map(\.volumeId).joined(separator: " and ") }
                .sorted()
            #expect(shared.isEmpty, "\(cited[0].forms[index].name): \(shared.joined(separator: "; ")) share one")
        }
    }

    /// Every volume whose id names an appendix or a microfiche supplement is cited with those words in all nine forms:
    /// the five appendices ("Appendix", "Appendix I", "Appendix II") and the five supplements. Until L104 three were not,
    /// in any form: `frus1877app`, `frus1894app2` and `frus1961-63v07-09mSupp`.
    @Test("Every citation names the appendix or the microfiche supplement its volume's id names, in every style and record")
    func namesWhatTheIdNames() throws {
        var checked: [String] = []
        var unnamed: [String] = []
        for entry in try testManifestEntries() {
            let id = entry.volumeId
            let words: String
            if id.range(of: #"^frus\d{4}app\d*$"#, options: .regularExpression) != nil {
                let number = id.components(separatedBy: "app").last ?? ""
                words = ["": "Appendix", "1": "Appendix I", "2": "Appendix II"][number] ?? "Appendix \(number)"
            } else if id.hasSuffix("mSupp") {
                words = "Microfiche Supplement"
            } else {
                continue
            }
            checked.append(id)
            // "Appendix I" is not found in "Appendix II".
            for form in Self.forms(of: entry)
            where form.text.range(of: words + "(?![A-Za-z])", options: .regularExpression) == nil {
                unnamed.append("\(id) \(form.name): \(form.text)")
            }
        }
        #expect(checked.count == 10, "\(checked)")
        #expect(unnamed.isEmpty,
                "\(unnamed.count) forms name no appendix or supplement:\n\(unnamed.joined(separator: "\n"))")
    }

    /// The volumes' notes, as a reader copies them, and the title their records carry: each with what its id names
    /// where its own title places such words. The appendix follows the title, as the 1894 and 1902 appendices' titles
    /// place theirs, and "Microfiche Supplement" follows the volume's number, as the other four supplements' titles place
    /// it. A volume title the complete title leaves out follows it, where the TEI's complete title places a volume's
    /// title in the other volumes: a Chicago note gives the 1872 parts' in italics after the locator, as the FAQ gives a
    /// volume's title (decision 161), and cites 1894's Appendix II whole, as it cites Appendix I. A Turabian note is
    /// Chicago's with the place of publication, and BibTeX writes the en dash as two hyphens.
    @Test("The volumes are cited with what their ids and their TEI name, in each style and record",
          arguments: [
            ("frus1877app",
             "_Papers Relating to the Foreign Relations of the United States_, Transmitted to Congress, With the Annual "
             + "Message of the President, December 3, 1877, Appendix (Washington, D.C.: Government Printing Office, "
             + "1877), Document 5.",
             "*Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual "
             + "Message of the President, December 3, 1877, Appendix* (Government Printing Office, 1877), doc. 5.",
             "Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual "
             + "Message of the President, December 3, 1877, Appendix"),
            ("frus1894app2",
             "_Foreign Relations of the United States_, 1894, Appendix II, Affairs in Hawaii (Washington, D.C.: "
             + "Government Printing Office, 1895), Document 5.",
             "*Foreign Relations of the United States, 1894, Appendix II, Affairs in Hawaii* (Government Printing "
             + "Office, 1895), doc. 5.",
             "Foreign Relations of the United States, 1894, Appendix II, Affairs in Hawaii"),
            ("frus1872p2v1",
             "_Papers Relating to the Foreign Relations of the United States_, Transmitted to Congress with the Annual "
             + "Message of the President, December 2, 1872, Part II, Volume I, Papers Relating to the Treaty of "
             + "Washington (Washington, D.C.: Government Printing Office, 1872), Document 5.",
             "*Papers Relating to the Foreign Relations of the United States, Transmitted to Congress with the Annual "
             + "Message of the President, December 2, 1872*, pt. 2, vol. 1, *Papers Relating to the Treaty of "
             + "Washington* (Government Printing Office, 1872), doc. 5.",
             "Papers Relating to the Foreign Relations of the United States, Transmitted to Congress with the Annual "
             + "Message of the President, December 2, 1872, Part II, Volume I, Papers Relating to the Treaty of "
             + "Washington"),
            ("frus1961-63v07-09mSupp",
             "_Foreign Relations of the United States_, 1961–1963, Volumes VII, VIII, IX, Microfiche Supplement, Arms "
             + "Control; National Security Policy; Foreign Economic Policy, eds. Evans Gerakas, David W. Mabon, David S. "
             + "Patterson, William F. Sanford, Jr., and Carolyn B. Yee (Washington, D.C.: Government Printing Office, "
             + "1997), Document 5.",
             "*Foreign Relations of the United States, 1961–1963*, ed. David S. Patterson, vols. 7, 8, 9, Microfiche "
             + "Supplement, *Arms Control; National Security Policy; Foreign Economic Policy*, ed. Evans Gerakas et al. "
             + "(Government Printing Office, 1997), doc. 5.",
             "Foreign Relations of the United States, 1961–1963, Volumes VII, VIII, IX, Microfiche Supplement, Arms "
             + "Control; National Security Policy; Foreign Economic Policy"),
          ] as [(String, String, String, String)])
    func citesTheVolumes(volumeId: String, historyAtState: String, chicago: String, recordTitle: String) throws {
        let entry = try #require(testManifestEntries().first { $0.volumeId == volumeId })
        let forms = Dictionary(uniqueKeysWithValues: Self.forms(of: entry).map { ($0.name, $0.text) })
        #expect(forms["historyAtState note"] == historyAtState)
        #expect(forms["chicago note"] == chicago)
        #expect(forms["turabian note"]
                == chicago.replacingOccurrences(of: "(Government", with: "(Washington, D.C.: Government"))
        #expect(forms["BibTeX booktitle"] == recordTitle.replacingOccurrences(of: "–", with: "--"))
        #expect(forms["RIS T2"] == recordTitle)
        #expect(forms["Zotero bookTitle"] == recordTitle)
    }

    /// The volumes' entries in a collection's Bibliography, in Chicago (Turabian's adds the place) and History at State,
    /// whose entry is its note with no document.
    @Test("The volumes' bibliography entries name them",
          arguments: [
            ("frus1877app",
             "*Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual "
             + "Message of the President, December 3, 1877, Appendix*. Government Printing Office, 1877."),
            ("frus1894app2",
             "*Foreign Relations of the United States, 1894, Appendix II, Affairs in Hawaii*. Government Printing Office, "
             + "1895."),
            ("frus1872p2v1",
             "*Papers Relating to the Foreign Relations of the United States, Transmitted to Congress with the Annual "
             + "Message of the President, December 2, 1872*. Pt. 2, vol. 1, *Papers Relating to the Treaty of "
             + "Washington*. Government Printing Office, 1872."),
            ("frus1961-63v07-09mSupp",
             "Patterson, David S., ed. *Foreign Relations of the United States, 1961–1963*. Vols. 7, 8, 9, Microfiche "
             + "Supplement, *Arms Control; National Security Policy; Foreign Economic Policy*, edited by Evans Gerakas, "
             + "David W. Mabon, David S. Patterson, William F. Sanford, Jr., and Carolyn B. Yee. Government Printing "
             + "Office, 1997."),
          ] as [(String, String)])
    func entriesOfTheVolumes(volumeId: String, chicago: String) throws {
        let entry = try #require(testManifestEntries().first { $0.volumeId == volumeId })
        let forms = Dictionary(uniqueKeysWithValues: Self.forms(of: entry).map { ($0.name, $0.text) })
        #expect(forms["chicago entry"] == chicago)
        #expect(forms["turabian entry"]
                == chicago.replacingOccurrences(of: ". Government", with: ". Washington, D.C.: Government"))
        let note = try #require(forms["historyAtState note"])
        #expect(forms["historyAtState entry"] == note.replacingOccurrences(of: ", Document 5.", with: "."))
    }

    /// The title every full citation reads (`VolumeManifestEntry.citationTitle`) is the manifest's, its whitespace
    /// normalized as `FRUSVolumeMetadata` normalized it until L104, for 545 of the 553 volumes, byte for byte. The
    /// eight it changes gain only what their ids name and the volume title their complete titles leave out, and a
    /// Chicago note reads the 1872 parts' as their volume's own title (`FRUSVolumeTitle.volumeTitle`).
    @Test("A citation's title is the manifest's for all but eight volumes, which gain what their ids and TEI name")
    func citationTitleChangesEightTitles() throws {
        let entries = try testManifestEntries()
        #expect(entries.count == 553)
        let changed = entries.filter {
            $0.citationTitle != $0.title.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
                .joined(separator: " ")
        }
        let treaty = (1...5).map { "frus1872p2v\($0)" }
        #expect(changed.map(\.volumeId).sorted()
                == treaty + ["frus1877app", "frus1894app2", "frus1961-63v07-09mSupp"])
        let titles = Dictionary(uniqueKeysWithValues: changed.map { ($0.volumeId, $0.citationTitle) })
        #expect(titles["frus1877app"] == "Papers Relating to the Foreign Relations of the United States, Transmitted "
                + "to Congress, With the Annual Message of the President, December 3, 1877, Appendix")
        #expect(titles["frus1894app2"] == "Foreign Relations of the United States, 1894, Appendix II, Affairs in Hawaii")
        #expect(titles["frus1961-63v07-09mSupp"] == "Foreign Relations of the United States, 1961–1963, Volumes "
                + "VII, VIII, IX, Microfiche Supplement, Arms Control; National Security Policy; Foreign Economic Policy")
        for (offset, number) in ["I", "II", "III", "IV", "V"].enumerated() {
            let title = titles[treaty[offset]] ?? ""
            #expect(title == "Papers Relating to the Foreign Relations of the United States, Transmitted to Congress "
                    + "with the Annual Message of the President, December 2, 1872, Part II, Volume \(number), Papers "
                    + "Relating to the Treaty of Washington", "\(treaty[offset])")
            #expect(FRUSVolumeTitle(title: title).volumeTitle == "Papers Relating to the Treaty of Washington",
                    "\(treaty[offset])")
        }
    }

    /// Every form of a citation of the six volumes whose complete title leaves out the volume's own title names it, as
    /// their TEI's `<title type="volume">` reads it (the owner's answer 209).
    @Test("The six volumes whose complete title leaves out their own title are cited with it, in every style and record",
          arguments: [
            ("frus1894app2", "Affairs in Hawaii"),
            ("frus1872p2v1", "Papers Relating to the Treaty of Washington"),
            ("frus1872p2v2", "Papers Relating to the Treaty of Washington"),
            ("frus1872p2v3", "Papers Relating to the Treaty of Washington"),
            ("frus1872p2v4", "Papers Relating to the Treaty of Washington"),
            ("frus1872p2v5", "Papers Relating to the Treaty of Washington"),
          ] as [(String, String)])
    func namesTheVolumeTitle(volumeId: String, volumeTitle: String) throws {
        let entry = try #require(testManifestEntries().first { $0.volumeId == volumeId })
        let unnamed = Self.forms(of: entry).filter { !$0.text.contains(volumeTitle) }.map(\.name)
        #expect(unnamed.isEmpty, "\(volumeId): \(unnamed.count) forms leave out \"\(volumeTitle)\": \(unnamed)")
    }

    /// Every screen shows a volume by `VolumeManifestEntry.displayTitle`, the title its full citation names (L119,
    /// the owner's answer 238), and a list's filter matches typed text against `titleMatchText`: the shown title,
    /// then the manifest's on a line of its own where the shown one does not contain it. Only the microfiche
    /// supplement's does not, since its shown title puts "Microfiche Supplement" after its volume numbers.
    @Test("A screen shows each volume by its citation's title, and a filter still finds it by the manifest's (L119)")
    func displayTitleIsTheCitationTitle() throws {
        let entries = try testManifestEntries()
        #expect(entries.count == 553)
        let shownOtherwise = entries.filter {
            $0.displayTitle != $0.citationTitle
                || VolumeManifestEntry.displayTitle(of: $0.title, volumeId: $0.volumeId) != $0.citationTitle
        }
        #expect(shownOtherwise.isEmpty, "shown otherwise than cited: \(shownOtherwise.map(\.volumeId))")
        let lost = entries.filter {
            !$0.titleMatchText.hasPrefix($0.displayTitle) || !$0.titleMatchText.contains($0.title)
        }
        #expect(lost.isEmpty, "a filter's text without the shown or the manifest's title: \(lost.map(\.volumeId))")
        let twoLines = entries.filter { $0.titleMatchText.contains("\n") }
        #expect(twoLines.map(\.volumeId) == ["frus1961-63v07-09mSupp"])
        #expect(twoLines.first?.titleMatchText.contains("IX, Arms Control") == true)
    }
}

#if !SWIFT_PACKAGE // reads the local TEI mirror and skips without it, and the web CI fails on a skip
// MARK: - A citation's title against the corpus (L104)

/// Every catalogue volume's citation title against its TEI, where the corpus mirror is present (L104, the owner's
/// answer 209). The TEI holds a volume's own title apart (`<title type="volume">`), and a full citation must name it:
/// every word of it is in the volume's citation title (`VolumeManifestEntry.citationTitle`). Measured on 2026-12-05 in
/// the corpus clone at `216cdb764`, 521 of the 553 catalogue volumes have one, and the manifest's complete titles hold
/// every word of it for 515, five of them in another case or order (`frus1861`, `frus1865p4`, `frus1919Russia`,
/// `frus1941v03`, `frus1943China`). Until L104 the other six were cited without it: `frus1894app2`'s "Affairs in
/// Hawaii", and "Papers Relating to the Treaty of Washington" for `frus1872p2v1` to `frus1872p2v5`.
///
/// It runs only with `TEST_RUNNER_FRUS_TEI_MIRROR` set on the xcodebuild process; without it, it is skipped, and a green
/// run proves nothing.
@Suite("A citation's title names its volume's own title, as the TEI reads it (L104)",
       .enabled(if: RealTEICorpus.hasVolumes(["frus1894app2", "frus1872p2v1"]),
                "requires FRUS_TEI_MIRROR pointing at a local frus TEI volumes mirror"))
struct CitationTitleCorpusTests {

    /// The words of `text` as the suite compares them: its letters and digits, in lower case.
    static func words(_ text: String) -> Set<String> {
        Set(text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init))
    }

    /// Each catalogue volume's `<title type="volume">`, its whitespace normalized, for the volumes that have one; and
    /// the volumes the mirror lacks. Only a file's head is read: the title statement opens the TEI header.
    static func volumeTitles(of entries: [VolumeManifestEntry],
                             in directory: URL) throws -> (titles: [String: String], missing: [String]) {
        var titles: [String: String] = [:]
        var missing: [String] = []
        for entry in entries {
            let url = directory.appendingPathComponent("\(entry.volumeId).xml")
            guard let handle = try? FileHandle(forReadingFrom: url) else {
                missing.append(entry.volumeId)
                continue
            }
            defer { try? handle.close() }
            let reader = VolumeTitleReader()
            let parser = XMLParser(data: try handle.read(upToCount: 1 << 18) ?? Data())
            parser.delegate = reader
            parser.parse()
            if let title = reader.title { titles[entry.volumeId] = title }
        }
        return (titles, missing)
    }

    @Test("Every word of each catalogue volume's TEI title is in its citation title")
    func everyVolumeTitleIsNamed() throws {
        let entries = try testManifestEntries()
        let read = try Self.volumeTitles(of: entries, in: try #require(RealTEICorpus.volumesDirectory))
        #expect(read.missing.isEmpty, "the mirror lacks \(read.missing)")
        #expect(read.titles.count == 521)
        let unnamed = entries.compactMap { entry -> String? in
            guard let volumeTitle = read.titles[entry.volumeId],
                  !Self.words(volumeTitle).isSubset(of: Self.words(entry.citationTitle)) else { return nil }
            return "\(entry.volumeId): \(volumeTitle)"
        }
        #expect(unnamed.isEmpty,
                "\(unnamed.count) citation titles leave out their volume's title:\n\(unnamed.joined(separator: "\n"))")
    }

    /// The kit's table (`VolumeManifestEntry.volumeTitlesLeftOut`) is the corpus's: the volumes whose complete title,
    /// as the manifest carries it, lacks a word of their TEI volume title, each with that title as the TEI reads it.
    /// So a volume re-titled or added upstream fails here rather than being cited without its title.
    @Test("The kit's table of volume titles is the volumes whose complete title leaves theirs out, as the TEI reads them")
    func tableIsTheCorpus() throws {
        let entries = try testManifestEntries()
        let read = try Self.volumeTitles(of: entries, in: try #require(RealTEICorpus.volumesDirectory))
        var leftOut: [String: String] = [:]
        for entry in entries {
            guard let volumeTitle = read.titles[entry.volumeId],
                  !Self.words(volumeTitle).isSubset(of: Self.words(entry.title)) else { continue }
            leftOut[entry.volumeId] = volumeTitle
        }
        #expect(leftOut == VolumeManifestEntry.volumeTitlesLeftOut)
    }
}

/// Reads the `<title type="volume">` of a TEI header's title statement, and stops at the statement's end.
private final class VolumeTitleReader: NSObject, XMLParserDelegate {
    /// The title read, its whitespace normalized; `nil` until one is read, and for an empty one.
    var title: String?
    /// The title's text while the parser is inside it.
    private var text: String?

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        if elementName == "title", attributeDict["type"] == "volume" { text = "" }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        text? += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?) {
        if elementName == "title", let read = text {
            let normalized = read.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            title = normalized.isEmpty ? nil : normalized
            text = nil
        }
        if elementName == "titleStmt" { parser.abortParsing() }
    }
}
#endif

// MARK: - FRUSNoteHeadTests

/// The note's opening (L43): the document by its correspondents and type, then its place and date, read from what
/// the volume prints.
struct FRUSNoteHeadTests {

    @Test("A heading of the form Type From Sender to Recipient takes the FAQ's order",
          arguments: [
            ("4. Telegram From the Embassy in Chile to the Department of State",
             "The Embassy in Chile to the Department of State, telegram"),
            ("Memorandum From Secretary of State Rogers to President Nixon",
             "Secretary of State Rogers to President Nixon, memorandum"),
            ("Telegram From the Mission to the United Nations to the Department of State",
             "The Mission to the United Nations to the Department of State, telegram"),
            ("Backchannel Message From the Ambassador to Vietnam (Bunker) to the President’s Assistant for National Security Affairs (Kissinger)",
             "The Ambassador to Vietnam (Bunker) to the President’s Assistant for National Security Affairs (Kissinger), backchannel message"),
            ("Aide-Mémoire From the Soviet Government to the Government of the United States",
             "The Soviet Government to the Government of the United States, aide-mémoire"),
            ("CIA Information Report From the Station in Saigon to the Agency",
             "The Station in Saigon to the Agency, CIA information report"),
          ] as [(String, String)])
    func typed(heading: String, description: String) {
        #expect(FRUSNoteHead.description(ofHeading: heading) == description)
    }

    @Test("Any other heading reads as printed, without the volume's number or one closing period",
          arguments: [
            ("The Chargé in the Soviet Union (Kennan) to the Secretary of State",
             "The Chargé in the Soviet Union (Kennan) to the Secretary of State"),
            ("No. 3. Mr. White to Mr. Fish.", "Mr. White to Mr. Fish"),
            ("2. Memorandum of Conversation", "Memorandum of Conversation"),
            ("5. Editorial Note", "Editorial Note"),
            ("Extract From a Letter From the Ambassador to the Secretary of State",
             "Extract From a Letter From the Ambassador to the Secretary of State"),
            ("Memorandum From the Ambassador to the U.S.", "The Ambassador to the U.S., memorandum"),
            ("No. 1. BY THE PRESIDENT OF THE UNITED STATES OF AMERICA:", "BY THE PRESIDENT OF THE UNITED STATES OF AMERICA"),
          ] as [(String, String)])
    func asPrinted(heading: String, description: String) {
        #expect(FRUSNoteHead.description(ofHeading: heading) == description)
    }

    @Test("A heading of the volume's number alone names nothing")
    func empty() {
        #expect(FRUSNoteHead.description(ofHeading: "") == nil)
        #expect(FRUSNoteHead.description(ofHeading: "12.") == nil)
        #expect(FRUSNoteHead.head(header: "", dateline: "Washington, May 5, 1962.") == nil)
    }

    @Test("The dateline gives its place and date, up to its first full date",
          arguments: [
            ("Santiago, March 25, 1969, 1700Z.", "Santiago, March 25, 1969"),
            ("Moscow, February 22, 1946—9 p.m. [Received February 22—3:52 p.m.]", "Moscow, February 22, 1946"),
            ("Washington, Monday, January 5, 1961.", "Washington, January 5, 1961"),
            ("London, 28th January, 1947.", "London, 28th January, 1947"),
            ("United States Legation, Buenos Ayres, September 12th, 1873. (Received October 20.)",
             "United States Legation, Buenos Ayres, September 12th, 1873"),
            ("[Washington,] March 3, 1961.", "[Washington], March 3, 1961"),
            ("February 22, 1946", "February 22, 1946"),
            ("Berlin, February 16, 1954—2 p.m. Dulles was in Berlin for the quadripartite meeting.",
             "Berlin, February 16, 1954"),
          ] as [(String, String)])
    func placeAndDate(dateline: String, expected: String) {
        #expect(FRUSNoteHead.placeAndDate(dateline: dateline) == expected)
    }

    @Test("A dateline with no full date gives none")
    func noDate() {
        #expect(FRUSNoteHead.placeAndDate(dateline: nil) == nil)
        #expect(FRUSNoteHead.placeAndDate(dateline: "Washington, undated.") == nil)
        #expect(FRUSNoteHead.placeAndDate(dateline: "Washington, June 1955.") == nil)
        #expect(FRUSNoteHead.placeAndDate(dateline: "St. Petersburg, December 18, 11 p.m.") == nil)
        #expect(FRUSNoteHead.head(header: "Editorial Note", dateline: "undated") == "Editorial Note")
    }

    @Test("Chicago and Turabian italics become the exporters' underscores")
    func italics() {
        #expect(CitationItalics.underscored("in *Foreign Relations*, vol. 6, *Eastern Europe*, doc. 1.")
                == "in _Foreign Relations_, vol. 6, _Eastern Europe_, doc. 1.")
        #expect(CitationItalics.underscored("_Foreign Relations_, 1946") == "_Foreign Relations_, 1946")
    }
}

// MARK: - CitationStyleTests

struct CitationStyleTests {

    #if !SWIFT_PACKAGE // the preference and SettingsKeys are the app's
    // Each test has defaults of its own. In the app's, which every suite in the process shares, each could remove or
    // replace the style the other had just written (#2320).
    @Test("The citation style preference defaults to historyAtState when unset")
    func defaultsToHistoryAtState() throws {
        let name = "CitationStyleTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }

        #expect(CitationStyle.current(in: defaults) == .historyAtState)
    }

    @Test("The citation style preference persists and round-trips through UserDefaults")
    func persistsAndRoundTrips() throws {
        let name = "CitationStyleTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }

        CitationStyle.setCurrent(.chicago, in: defaults)
        #expect(CitationStyle.current(in: defaults) == .chicago)
        #expect(defaults.string(forKey: SettingsKeys.citationStyle) == "chicago")

        CitationStyle.setCurrent(.turabian, in: defaults)
        #expect(CitationStyle.current(in: defaults) == .turabian)
    }
    #endif

    @Test("makeFormatter() resolves each style to its expected formatter type")
    func makeFormatterResolvesEachStyle() {
        #expect(CitationStyle.historyAtState.makeFormatter() is HistoryAtStateCitationFormatter)
        #expect(CitationStyle.chicago.makeFormatter() is ChicagoCitationFormatter)
        #expect(CitationStyle.turabian.makeFormatter() is TurabianCitationFormatter)
    }
}

// MARK: - CitationPunctuationTests

/// Pins `CitationPunctuation.withoutTerminalPeriod(_:)` (#1392), the one rule every caller that
/// continues a citation shares: the Archives Visit packet's "Pointed at" and drawn-from lines and
/// the collection exporters' "See also:" line.
///
/// Its doc comment claims that ALL THREE formatters end every citation with a period, with a
/// printed number and without one. That claim is what makes removing one period safe, so the
/// first test checks it for every `CitationStyle` and both branches, against a real manifest
/// entry rather than a hand-built volume.
struct CitationPunctuationTests {

    /// The volume #1392's type case sits beside — its editor list prints "Sanford, Jr., and",
    /// so a citation from it contains ".," that no rule may touch. Since L54 a Chicago or Turabian note names the
    /// first of its editors and "et al." (decision 258), whose period no rule may touch either; History at State
    /// names them all.
    private static let volumeId = "frus1952-54v01p1"

    @Test("Every style ends in one period, and exactly that one comes off (#1392)",
          arguments: CitationStyle.allCases)
    func everyStyleLosesExactlyItsTerminalPeriod(style: CitationStyle) throws {
        let entry = try #require(
            try testManifestEntries().first { $0.volumeId == Self.volumeId },
            "the bundled manifest must carry \(Self.volumeId)")
        let volume = FRUSVolumeMetadata(entry)
        var checked = 0
        for number in ["41", nil] as [String?] {
            let document = FRUSDocumentMetadata(documentId: "d41", documentNumber: number,
                                                header: "", dateline: nil)
            let citation = style.makeFormatter().format(document: document, volume: volume)
            let stripped = CitationPunctuation.withoutTerminalPeriod(citation)
            #expect(citation.hasSuffix("."), """
                \(style) \(number == nil ? "without" : "with") a number no longer ends in a \
                period, so the helper's premise is false for it: \(citation)
                """)
            #expect(stripped + "." == citation, "exactly one character, the period, comes off")
            #expect(!stripped.hasSuffix("."), "\(style) left a period behind: \(stripped)")
            #expect(stripped.contains(style == .historyAtState ? "Sanford, Jr., and" : "David M. Baehler et al. ("),
                    "the editor list's own punctuation must survive — the rule touches the end only")
            checked += 1
        }
        #expect(checked == 2)
    }

    /// The other branch: a string with no terminal period comes back as it was. That is the
    /// data sources' `volumeId/documentId` fallback for a volume the manifest does not know,
    /// which a caller then ends with its own period ("frus1952-54v99/d4, footnote 3.").
    @Test("A citation without a terminal period is returned unchanged (#1392)")
    func noTerminalPeriodIsUnchanged() {
        #expect(CitationPunctuation.withoutTerminalPeriod("frus1952-54v99/d4") == "frus1952-54v99/d4")
        #expect(CitationPunctuation.withoutTerminalPeriod("").isEmpty)
    }

    /// "Exactly one": a string ending in two periods keeps one. No formatter produces that, but
    /// the doc comment promises it, and a `while hasSuffix(".")` loop would break the promise on
    /// a designation that ends in an abbreviation followed by a stop.
    @Test("Only the last of two trailing periods is removed (#1392)")
    func removesOnlyOnePeriod() {
        #expect(CitationPunctuation.withoutTerminalPeriod("Paris Peace Conf..") == "Paris Peace Conf.")
    }
}

// MARK: - CitationPlainTextTests

/// Pins `CitationPlainText.plain(_:)` on each style's own citations: the text Copy Citation and the
/// share sheet hand out, and the text FRUS Explorer Light's Cite will copy.
///
/// It reaches that text two ways. On Apple platforms it parses the citation as Markdown; on Linux,
/// whose Foundation cannot, it strips the paired `_…_` and `*…*` markers. The app's test run checks
/// the parse and `swift test` on Linux checks the strip, against the same expectations, so a citation
/// the two would copy differently fails one of them. The titles are real ones with punctuation
/// Markdown could misread: Potsdam's parentheses, the 1902 appendix's quoted ship names and the 1873
/// volume's semicolon, each cited with a printed number and without one. Markdown the formatters
/// never write (an escape, a link, an underscore inside a word) is out of scope, since the two ways
/// differ there.
struct CitationPlainTextTests {

    /// Three volumes from the bundled manifest, each with the series name the history.state.gov
    /// style italicizes.
    static let volumes: [(volume: FRUSVolumeMetadata, series: String)] = [
        (makeVolume(title: "Foreign Relations of the United States, Diplomatic Papers, The Conference of Berlin (The Potsdam Conference), 1945, Volume II",
                    editors: ["Richardson Dougall"], publicationDate: "1960"),
         "Foreign Relations of the United States"),
        (makeVolume(title: "Foreign Relations of the United States, 1902, Appendix I, Whaling and Sealing Claims Against Russia, On Account of Arrest and Seizure of the American Vessels “Cape Horn Pigeon,” “James Hamilton Lewis,” “C. H. White,” and “Kate and Anna”",
                    editors: [], publicationDate: "1903"),
         "Foreign Relations of the United States"),
        (makeVolume(title: "Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual Message of the President, December 1, 1873, Part I, General Correspondence; and Papers Relating to Naturalization and Expatriation, Volume I",
                    editors: [], publicationDate: "1873"),
         "Papers Relating to the Foreign Relations of the United States"),
    ]

    @Test("Every style's citation copies with only its title's italic markers removed, with a number and without")
    func eachStyleCopiesWithoutItsMarkers() {
        var checked = 0
        for (volume, series) in Self.volumes {
            for number in ["710", nil] as [String?] {
                let document = makeDocument(documentNumber: number)
                for style in CitationStyle.allCases {
                    let citation = style.makeFormatter().format(document: document, volume: volume)
                    // The history.state.gov style italicizes the series name; Chicago's and Turabian's notes
                    // italicize the series with its years and the volume's own title, each apart (L43).
                    let italic = style == .historyAtState ? series : FRUSVolumeTitle(title: volume.title).series
                    let marker = style == .historyAtState ? "_" : "*"
                    #expect(citation.contains(marker + italic + marker), "\(style): \(citation)")
                    #expect(CitationPlainText.plain(citation)
                            == citation.replacingOccurrences(of: marker, with: ""),
                            "\(style) \(number == nil ? "without" : "with") a number: \(citation)")
                    checked += 1
                }
            }
        }
        #expect(checked == 18)

        // What a reader copies, in full.
        let potsdam = Self.volumes[0].volume
        let document = makeDocument(documentNumber: "710")
        let title = "Foreign Relations of the United States, Diplomatic Papers, The Conference of Berlin (The Potsdam Conference), 1945, Volume II"
        #expect(CitationPlainText.plain(HistoryAtStateCitationFormatter().format(document: document, volume: potsdam))
                == "\(title), ed. Richardson Dougall (Washington: Government Printing Office, 1960), Document 710.")
        let note = "Memorandum of Conversation, Washington, January 20, 1969, in Foreign Relations of the United States, "
            + "Diplomatic Papers, vol. 2, The Conference of Berlin (The Potsdam Conference), 1945, ed. Richardson Dougall"
        #expect(CitationPlainText.plain(ChicagoCitationFormatter().format(document: document, volume: potsdam))
                == "\(note) (Government Printing Office, 1960), doc. 710.")
        #expect(CitationPlainText.plain(TurabianCitationFormatter().format(document: document, volume: potsdam))
                == "\(note) (Washington: Government Printing Office, 1960), doc. 710.")
    }
}

// MARK: - CitableDocumentNumberTests (#1406)

/// The one rule every export site that starts from an id now calls (#1406), branch by branch.
///
/// Every fixture is a real corpus shape: 83 `d373a`-style ids whose `@n` is the id's tail, 628
/// microfiche-supplement ids (`eta_d1`, `@n` `ETA–1`), 19 appendix ids (`appA`, `@n` `331`), 217
/// Potsdam ids whose `@n` is a bracketed description, and 313,622 `d` + integer ids whose `@n` is
/// the integer (three with a trailing space).
@Suite("Citable document number (#1406)")
struct CitableDocumentNumberTests {

    /// Potsdam's unnumbered documents carry this `@n` (`frus1945Berlinv02/d710a-1`).
    static let potsdamN = "[Unnumbered document following Document 710 (#1)]"

    @Test("A stored number is cited as printed")
    func storedNumberIsCitedAsPrinted() {
        #expect(CitableDocumentNumber.resolve(printed: "373a", documentId: "d373a") == "373a")
        #expect(CitableDocumentNumber.resolve(printed: "ETA–1", documentId: "eta_d1") == "ETA–1")
        #expect(CitableDocumentNumber.resolve(printed: "331", documentId: "appA") == "331")
        #expect(CitableDocumentNumber.resolve(printed: "12", documentId: "d12") == "12")
        // frus1917-72PubDipv07/d151 stores "151 " — the parser trims, and so does the rule.
        #expect(CitableDocumentNumber.resolve(printed: "151 ", documentId: "d151") == "151")
    }

    /// The bracketed description is not a number, and the id is NOT tried in its place — even an
    /// id that would spell one. One fixture per id shape, so neither conjunct stands in for the
    /// other.
    @Test("A bracketed @n cites no number, and never falls back to the id")
    func bracketedDescriptionCitesNoNumber() {
        #expect(CitableDocumentNumber.resolve(printed: Self.potsdamN, documentId: "d710a-1") == nil)
        #expect(CitableDocumentNumber.resolve(printed: Self.potsdamN, documentId: "d710") == nil,
                "a stored description must win over an id that happens to spell a number")
        #expect(CitableDocumentNumber.isEditorialDescription(Self.potsdamN))
        #expect(!CitableDocumentNumber.isEditorialDescription("373a"))
    }

    /// Nothing stored — the volume is not indexed here — so the id stands in where it IS the
    /// number, and nowhere else.
    @Test("With nothing stored, only an id that spells the number is used",
          arguments: [("d12", "12"), ("d0012", "12"), ("d373a", "373a"), ("d550A", "550A")])
    func unindexedIdsThatSpellANumber(_ id: String, _ expected: String) {
        #expect(CitableDocumentNumber.resolve(printed: nil, documentId: id) == expected)
        // An empty stored value counts as none.
        #expect(CitableDocumentNumber.resolve(printed: "", documentId: id) == expected)
        #expect(CitableDocumentNumber.resolve(printed: "  ", documentId: id) == expected)
    }

    @Test("With nothing stored, every other id shape is number-less",
          arguments: ["eta_d1", "d710a-1", "appA", "appendix-A", "s05sub04", "d", "dx", "d12ab"])
    func unindexedIdsThatDoNot(_ id: String) {
        #expect(CitableDocumentNumber.resolve(printed: nil, documentId: id) == nil,
                "\(id) names a record, not a printed number")
    }

    /// The Mac collection row's label — all three branches. A document the volume prints WITHOUT a number reads
    /// "Unnumbered (d710a-1)" (#1493, the owner's decision D5), where it used to read as its bare id; a document whose
    /// number this device does not know — its volume not indexed, its id not a number — still reads as its id, because
    /// calling it unnumbered would be false (`eta_d1` prints ETA–1).
    @Test("The row label reads \"Document N\" with a number, \"Unnumbered (id)\" when the volume prints none, else the id")
    func rowLabel() {
        #expect(CitableDocumentNumber.rowLabel(printed: "373a", documentId: "d373a") == "Document 373a")
        #expect(CitableDocumentNumber.rowLabel(printed: "ETA–1", documentId: "eta_d1") == "Document ETA–1")
        #expect(CitableDocumentNumber.rowLabel(printed: nil, documentId: "d12") == "Document 12")
        #expect(CitableDocumentNumber.rowLabel(printed: Self.potsdamN, documentId: "d710a-1") == "Unnumbered (d710a-1)",
                "a document the volume prints without a number must not read as its bare id (#1493)")
        #expect(CitableDocumentNumber.rowLabel(printed: nil, documentId: "eta_d1") == "eta_d1",
                "a number this device does not know is not \"unnumbered\"")
        #expect(CitableDocumentNumber.rowLabel(printed: nil, documentId: "d710a-1") == "d710a-1",
                "with nothing stored, even a Potsdam-shaped id is not known to be unnumbered")
    }
}

#if !SWIFT_PACKAGE // the two suites below need the app's ManifestStore, AppState with its stores, exporters and generated blocks
// MARK: - PrintedDocumentNumberExportTests (#1406)

/// The printed number reaches every export site, through the real index (#1406).
///
/// One fixture volume, indexed once per test: `frus1865p1` (so the bundled manifest supplies real
/// volume metadata) holding `d373` (`@n` 373), `d373a` (`@n` 373a — the real `frus1865p1/d373a`),
/// an appendix-shaped `appA` (`@n` 331, as in `frus1981-88v11`), a microfiche-supplement-shaped
/// `eta_d1` (`@n` ETA–1) and a Potsdam-shaped `d710a-1` whose `@n` is the editors' bracketed
/// description. Before #1406 every site parsed the number from the id, so `d373a`, `appA` and
/// `eta_d1` were cited with NO number.
///
/// **`appA` and `eta_d1` are the fixtures that pin each SITE**, and `d373a` cannot be: with nothing
/// stored, `CitableDocumentNumber` still reads `373a` out of the id, so a site that dropped the
/// stored number would pass every `d373a` assertion. The other two numbers exist only in the index.
@Suite("Printed document numbers in exports (#1406)")
@MainActor
struct PrintedDocumentNumberExportTests {

    static let volumeId = "frus1865p1"

    /// The volume the trip packet's test indexes the fixture as, since its drawn-from channel reads source notes, and a volume
    /// for 1906 or earlier has none since index version 81 (row L171, the owner's answer 795).
    static let volumeWithSourceNotes = "frus1952-54v01p1"

    /// The fixture's five documents. d373 cross-references d373a and appA (the "See also:" line);
    /// d373a and eta_d1 carry a footnote citing an unresolvable lot (a pointed-at seeding in a
    /// packet); every document has a source note (a drawn-from seeding, in ``volumeWithSourceNotes``).
    static let volumeXML = """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
          <div type="document" xml:id="d373" n="373">
            <head>Mr. Seward to Mr. Adams<note n="1" type="source" xml:id="d373fn1">Source: Department of State, Central Files, 611.93/12–854. Secret.</note></head>
            <p>See <ref target="#d373a">the enclosure</ref> and <ref target="#appA">the appendix</ref>.</p>
          </div>
          <div type="document" xml:id="d373a" n="373a">
            <head>Mr. Seward to Mr. Adams<note n="1" type="source" xml:id="d373afn1">Source: Department of State, Central Files, 611.93/12–954. Secret.</note></head>
            <p>Body.<note n="2" xml:id="d373afn2">Not printed. (Department of State, Lot 99 D 999, CF 1)</note></p>
          </div>
          <div type="document" xml:id="appA" n="331">
            <head>Appendix A<note n="1" type="source" xml:id="appAfn1">Source: Department of State, Central Files, 611.93/12–1254. Secret.</note></head>
            <p>Body.</p>
          </div>
          <div type="document" xml:id="eta_d1" n="ETA–1">
            <head>Telegram<note n="1" type="source" xml:id="eta_d1fn1">Source: Department of State, Central Files, 611.93/12–1154. Secret.</note></head>
            <p>Body.<note n="2" xml:id="eta_d1fn2">Not printed. (Department of State, Lot 99 D 998, CF 2)</note></p>
          </div>
          <div type="document" xml:id="d710a-1" n="[Unnumbered document following Document 710 (#1)]">
            <head>Joint Chiefs of Staff Minutes<note n="1" type="source" xml:id="d710a-1fn1">Source: Department of State, Central Files, 611.93/12–1054. Secret.</note></head>
            <p>Body.</p>
          </div>
        </body></text></TEI>
        """

    /// The manifest entry of the volume the fixture is indexed as.
    static func manifestEntry(_ volumeId: String = PrintedDocumentNumberExportTests.volumeId) throws -> VolumeManifestEntry {
        try #require(ManifestStore().bundledEntries.first { $0.volumeId == volumeId },
                     "the bundled manifest must carry \(volumeId)")
    }

    /// Indexes the fixture, as `volumeId`, into a fresh database under `dir`.
    static func indexedPipeline(in dir: URL, as volumeId: String = PrintedDocumentNumberExportTests.volumeId)
        async throws -> (IndexingPipeline, URL) {
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try Data(volumeXML.utf8).write(to: volumes.appendingPathComponent("\(volumeId).xml"))
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: dbURL),
                                            databaseURL: dbURL, volumesDirectory: volumes,
                                            concurrencyLimit: 1)
        try await pipeline.indexVolume(volumeId)
        return (pipeline, dbURL)
    }

    /// A fresh temp directory, removed by the caller's `defer`.
    static func tempDir() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("printed-number-\(UUID().uuidString)", isDirectory: true)
    }

    /// The citation's tail after the publication parenthetical — what #1406 is about.
    static let publication = "(Washington, D.C.: Government Printing Office, 1866)"

    @Test("The batched read returns what the index stores, across a chunk boundary")
    func batchedReadReturnsStoredNumbers() async throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let (pipeline, _) = try await Self.indexedPipeline(in: dir)
        // d373 in the first 500-key statement, the other four in the second; 600 absent keys.
        var keys: [(volumeId: String, documentId: String)] = [(Self.volumeId, "d373")]
        keys += (0..<600).map { (volumeId: Self.volumeId, documentId: "absent\($0)") }
        keys += ["d373a", "appA", "eta_d1", "d710a-1"].map { (volumeId: Self.volumeId, documentId: $0) }
        let numbers = try await pipeline.documentNumbersByKey(keys)
        #expect(numbers == [
            "frus1865p1/d373": "373",
            "frus1865p1/d373a": "373a",
            "frus1865p1/appA": "331",
            "frus1865p1/eta_d1": "ETA–1",
            "frus1865p1/d710a-1": CitableDocumentNumberTests.potsdamN,
        ], "got \(numbers)")
        #expect(try await pipeline.documentNumbersByKey([]).isEmpty)
    }

    /// The trip packet: both channels — the drawn-from seeding and the pointed-at seeding — cite
    /// the printed number.
    @Test("A trip packet cites the printed number in both channels, and the Potsdam document with none")
    func tripPacketCitesThePrintedNumber() async throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let volumeId = Self.volumeWithSourceNotes
        let publication = "(Washington, D.C.: Government Printing Office, 1983)"
        let (pipeline, _) = try await Self.indexedPipeline(in: dir, as: volumeId)
        let dataSource = TripPacketDataSource(pipeline: pipeline,
                                              manifestMap: [volumeId: try Self.manifestEntry(volumeId)])
        let model = await TripPacketBuilder.build(
            documents: ["d373", "d373a", "eta_d1", "d710a-1"].map { (volumeId, $0) },
            researchQuestion: nil, dataSource: dataSource)

        let drawn = model.targets.flatMap(\.drawnFrom)
        let pointed = model.targets.flatMap(\.pointedAt)
        try #require(drawn.count == 4, "four drawn-from seedings, got \(drawn.count)")
        func drawnCitation(_ id: String) throws -> String {
            try #require(drawn.first { $0.documentId == id }, "no drawn-from seeding for \(id)").citation
        }
        func pointedCitation(_ id: String) throws -> String {
            try #require(pointed.first { $0.documentId == id },
                         "\(id)'s footnote must seed the pointed-at channel").citation
        }
        let plain = try drawnCitation("d373")
        let lettered = try drawnCitation("d373a")
        let supplement = try drawnCitation("eta_d1")
        let unnumbered = try drawnCitation("d710a-1")
        let letteredFootnote = try pointedCitation("d373a")
        let supplementFootnote = try pointedCitation("eta_d1")
        #expect(plain.hasSuffix("\(publication), Document 373."), "drawn-from: \(plain)")
        #expect(lettered.hasSuffix("\(publication), Document 373a."), "drawn-from: \(lettered)")
        #expect(supplement.hasSuffix("\(publication), Document ETA–1."), "drawn-from: \(supplement)")
        #expect(unnumbered.hasSuffix("\(publication)."), """
            A document the volume prints without a number is cited without one, never as \
            "Document [Unnumbered …]": \(unnumbered)
            """)
        #expect(letteredFootnote.hasSuffix("\(publication), Document 373a."),
                "pointed-at: \(letteredFootnote)")
        #expect(supplementFootnote.hasSuffix("\(publication), Document ETA–1."),
                "pointed-at: \(supplementFootnote)")
    }

    /// The collection export: the document heading, the excerpt's source line, the "See also:"
    /// line and the bibliography block — four sites, one resolve.
    @Test("A collection export cites the printed number at every site that names a document")
    func collectionExportCitesThePrintedNumber() async throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let (pipeline, dbURL) = try await Self.indexedPipeline(in: dir)
        let appState = AppState()
        appState.indexingPipeline = pipeline
        appState.crossReferenceStore = try CrossReferenceStore(databaseURL: dbURL)

        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let coll = Collection(name: "Numbers")
        context.insert(coll)
        func entry(_ documentId: String, _ order: Int) -> CollectionEntry {
            let entry = CollectionEntry(collectionId: coll.id, documentId: documentId,
                                        volumeId: Self.volumeId, sortOrder: order)
            entry.collection = coll
            context.insert(entry)
            return entry
        }
        let plain = entry("d373", 0)
        plain.includeRelatedDocuments = true
        let lettered = entry("d373a", 1)
        let appendix = entry("appA", 2)
        let unnumbered = entry("d710a-1", 3)
        // eta_d1 is quoted but is NOT a document entry, so no other read reaches its number: the
        // excerpt's source line gets it only if the batch reads the excerpts' documents too.
        let excerpts = ["d373a", "eta_d1"].enumerated().map { offset, id in
            let excerpt = entry(id, 4 + offset)
            excerpt.entryKind = .excerpt
            excerpt.text = "A quoted passage."
            return excerpt
        }
        let bibliography = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "",
                                           sortOrder: 6)
        bibliography.entryKind = .generated
        bibliography.generatedBlockType = CollectionGeneratedBlockType.bibliography.rawValue
        bibliography.collection = coll
        context.insert(bibliography)
        try context.save()

        let resolver = CollectionContentResolver(appState: appState, modelContext: context)
        let items = try await resolver.resolve(
            collection: coll,
            entries: [plain, lettered, appendix, unnumbered] + excerpts + [bibliography],
            allNotes: [], purpose: .preview)

        // The document headings.
        let docs = items.documents
        try #require(docs.map(\.documentId) == ["d373", "d373a", "appA", "d710a-1"],
                     "four document items in order, got \(docs.map(\.documentId))")
        #expect(docs[0].citation.hasSuffix("\(Self.publication), Document 373."), "\(docs[0].citation)")
        #expect(docs[1].citation.hasSuffix("\(Self.publication), Document 373a."), "\(docs[1].citation)")
        #expect(docs[2].citation.hasSuffix("\(Self.publication), Document 331."), "\(docs[2].citation)")
        #expect(docs[3].citation.hasSuffix("\(Self.publication)."),
                "the Potsdam shape stays number-less: \(docs[3].citation)")

        // The "See also:" line — d373 cross-references two members, each by its short form since L49, which names the
        // printed number as the full citation does.
        let seeAlso = docs[0].relatedDocumentCitations
        try #require(seeAlso.count == 2, "d373's See also: line cites its two members: \(seeAlso)")
        #expect(seeAlso.contains("_FRUS_, 1865, pt. I, doc. 373a."), "\(seeAlso)")
        #expect(seeAlso.contains("_FRUS_, 1865, pt. I, doc. 331."), "\(seeAlso)")

        // The excerpts' source lines.
        let quoted = items.compactMap { item -> CollectionExportExcerpt? in
            if case .excerpt(let payload) = item { return payload }
            return nil
        }
        try #require(quoted.map(\.documentId) == ["d373a", "eta_d1"])
        #expect(quoted[0].citation.hasSuffix("\(Self.publication), Document 373a."), "\(quoted[0].citation)")
        #expect(quoted[1].citation.hasSuffix("\(Self.publication), Document ETA–1."), "\(quoted[1].citation)")

        // The bibliography block, in series order: 331 < 373 < 373a, number-less last. Since L54 the volume is cited
        // once, its citation with no document, and each member follows by its printed number (the Collections design's
        // A10), where each member was a full citation of its own.
        let blocks = items.compactMap { item -> CollectionGeneratedBlock? in
            if case .generated(let block) = item { return block }
            return nil
        }
        try #require(blocks.count == 1)
        let rows = blocks[0].rows.map(\.text)
        try #require(rows.count == 5, "the volume's entry and a row per member, got \(rows)")
        #expect(rows[0].hasSuffix("\(Self.publication)."), "the volume, cited with no document: \(rows)")
        #expect(rows[1] == "Document 331", "series order: \(rows)")
        #expect(rows[2] == "Document 373", "series order: \(rows)")
        #expect(rows[3] == "Document 373a", "373a sorts after 373: \(rows)")
        #expect(rows[4] == "Unnumbered (d710a-1)", "number-less last: \(rows)")
    }

    /// The inspector's placeholder citation — the indexed path and the no-index fallback.
    @Test("The inspector's export citation names the printed number, with or without an index")
    func inspectorCitation() async throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let (pipeline, _) = try await Self.indexedPipeline(in: dir)
        let entry = try Self.manifestEntry()
        func citation(_ id: String, _ pipeline: IndexingPipeline?) async -> String {
            await CollectionEntryInspector.exportCitation(
                documentId: id, volumeId: Self.volumeId, manifestEntry: entry, pipeline: pipeline)
        }

        let indexed = await citation("eta_d1", pipeline)
        #expect(indexed.hasSuffix("\(Self.publication), Document ETA–1."), "\(indexed)")
        let lettered = await citation("d373a", pipeline)
        #expect(lettered.hasSuffix("\(Self.publication), Document 373a."), "\(lettered)")
        let potsdam = await citation("d710a-1", pipeline)
        #expect(potsdam.hasSuffix("\(Self.publication)."), "\(potsdam)")
        // No index: the id stands in where it spells the number, and nowhere else.
        let unindexed = await citation("d373a", nil)
        #expect(unindexed.hasSuffix("\(Self.publication), Document 373a."), "\(unindexed)")
        let supplement = await citation("eta_d1", nil)
        #expect(supplement.hasSuffix("\(Self.publication)."), "\(supplement)")
    }

    /// The macOS manager's row numbers come from this load; the label itself is
    /// `CitableDocumentNumber.rowLabel`, tested above. (The row is macOS-only, so no iOS test can
    /// draw it. Its `printedNumber` has no default, so the compiler refuses a construction site
    /// that leaves the number out — measured by deleting the argument, which fails the macOS build.)
    @Test("The collection manager's number load reads the index, and is empty without one")
    func managerNumberLoad() async throws {
        let dir = Self.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let (pipeline, _) = try await Self.indexedPipeline(in: dir)
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let coll = Collection(name: "Rows")
        context.insert(coll)
        let heading = CollectionEntry(collectionId: coll.id, documentId: "", volumeId: "", sortOrder: 0)
        heading.entryKind = .heading
        let entries = [heading] + ["d373a", "eta_d1", "d710a-1"].enumerated().map {
            CollectionEntry(collectionId: coll.id, documentId: $0.element,
                            volumeId: Self.volumeId, sortOrder: $0.offset + 1)
        }
        for entry in entries { context.insert(entry) }

        let appState = AppState()
        #expect(await CollectionEntryData.documentNumbers(for: entries, appState: appState).isEmpty,
                "no index, no numbers — the rows fall back to what the id spells")
        appState.indexingPipeline = pipeline
        let numbers = await CollectionEntryData.documentNumbers(for: entries, appState: appState)
        #expect(numbers == ["frus1865p1/d373a": "373a",
                            "frus1865p1/eta_d1": "ETA–1",
                            "frus1865p1/d710a-1": CitableDocumentNumberTests.potsdamN],
                "got \(numbers)")
        #expect(CitableDocumentNumber.rowLabel(printed: numbers["frus1865p1/eta_d1"],
                                               documentId: "eta_d1") == "Document ETA–1")
    }
}

// MARK: - GeneratedBlockNumberTests (#1406)

/// A block conformer whose citation SHOWS the printed number it was handed, so each block is seen
/// to read the numbers it fetched — the hermetic sibling of `CollectionTests`'s fixture, which
/// holds only unindexed documents.
@MainActor
private struct NumberedBlockSource: CollectionGeneratedBlockDataSource {
    /// The printed numbers the index "stores", keyed `volumeId/documentId`.
    var numbers: [String: String]
    /// `document_sources` rows.
    var sources: [CollectionGeneratedBlocks.SourceRecord] = []
    /// Rollup mentions.
    var mentions: [CollectionGeneratedBlocks.PersonMention] = []
    /// User tags.
    var tags: [CollectionGeneratedBlocks.TagRecord] = []
    /// `document_dates` rows, keyed `volumeId/documentId`.
    var dates: [String: DocumentDateMetadata] = [:]
    /// The pages each document is printed on, keyed `volumeId/documentId` (L54), which the Bibliography prints.
    var pages: [String: ClosedRange<Int>] = [:]

    func printedPages(for documents: [(volumeId: String, documentId: String)]) async -> [String: ClosedRange<Int>] {
        pages
    }

    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "\(volumeId)/\(documentId) n=\(printedNumber ?? "nil")"
    }
    func documentNumbers(for documents: [(volumeId: String, documentId: String)])
        async -> [String: String] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return numbers.filter { keys.contains($0.key) }
    }
    func dateMetadata(for documents: [(volumeId: String, documentId: String)])
        async -> [String: DocumentDateMetadata] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return dates.filter { keys.contains($0.key) }
    }
    func documentSources(for documents: [(volumeId: String, documentId: String)])
        async -> [CollectionGeneratedBlocks.SourceRecord] { sources }
    func archivalResolution(recordGroup: String?, lotFile: String?)
        -> CollectionGeneratedBlocks.ArchivalLink? { nil }
    func personMentions(for documents: [(volumeId: String, documentId: String)])
        async -> [CollectionGeneratedBlocks.PersonMention] { mentions }
    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { tags }
}

/// Every generated block names a document by its printed number (#1406).
@Suite("Generated blocks read printed numbers (#1406)")
@MainActor
struct GeneratedBlockNumberTests {

    static let volume = "v"
    /// `eta_d1`'s number exists only here, so it is the fixture that shows a block READ the
    /// stored number (a block that dropped it would still read `373a` out of `d373a`).
    static let numbers = [
        "v/d373": "373", "v/d373a": "373a", "v/d374": "374", "v/eta_d1": "ETA–1",
        "v/d710a-1": CitableDocumentNumberTests.potsdamN,
    ]
    static func docs(_ ids: [String]) -> [(volumeId: String, documentId: String)] {
        ids.map { (volumeId: volume, documentId: $0) }
    }

    /// Since L54 the Bibliography cites the volume once and names each document under it by the number the store holds
    /// (the Collections design's A10), where it handed each document's citation that number; `ETA–1` still shows the
    /// block READ it, and the Potsdam document reads as #1493's unnumbered label.
    @Test("The bibliography sorts 373 < 373a < 374 < ETA–1, number-less last, and names each document by its number")
    func bibliographyOrderAndNumbers() async {
        let block = await CollectionGeneratedBlocks.resolve(
            type: .bibliography, documents: Self.docs(["d374", "d710a-1", "eta_d1", "d373a", "d373"]),
            dataSource: NumberedBlockSource(numbers: Self.numbers))
        #expect(block.rows.map(\.text) == [
            "v", "Document 373", "Document 373a", "Document 374", "Document ETA–1", "Unnumbered (d710a-1)",
        ])
    }

    /// Two documents printing the same number sort by id — the tie-break the comparison needs to
    /// be a strict order (no two ids in one shipped volume share an `@n`, so this is a guard).
    /// The two rows read alike by number since L54, so each document's page tells them apart.
    @Test("Two documents printing one number sort by id")
    func equalNumbersSortById() async {
        var source = NumberedBlockSource(numbers: ["v/d331": "331", "v/appA": "331"])
        source.pages = ["v/appA": 1...1, "v/d331": 2...2]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .bibliography, documents: Self.docs(["d331", "appA"]), dataSource: source)
        #expect(block.rows.map(\.text) == ["v", "Document 331, p. 1", "Document 331, p. 2"])
    }

    @Test("The chronology's undated rows hand each citation its number")
    func chronologyCitations() async {
        let block = await CollectionGeneratedBlocks.resolve(
            type: .chronology, documents: Self.docs(["d373a"]),
            dataSource: NumberedBlockSource(numbers: Self.numbers))
        #expect(block.rows.map(\.text).contains("v/d373a n=373a"), "\(block.rows.map(\.text))")
    }

    /// The chronology's DATED rows cite through a second call, on the row's secondary text, and a
    /// source with no dates never reaches it (#1406 review) — so this one dates `eta_d1`, whose
    /// number exists only in the index, and leaves `d373a` undated beside it.
    @Test("The chronology's dated rows hand each citation its number")
    func chronologyDatedCitations() async {
        var source = NumberedBlockSource(numbers: Self.numbers)
        source.dates = ["v/eta_d1": DocumentDateMetadata(dateISO: "1958-03-02", dateISOMax: nil,
                                                         precision: .day, certainty: nil)]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .chronology, documents: Self.docs(["eta_d1", "d373a"]), dataSource: source)
        let dated = block.rows.filter { $0.secondaryText != nil }
        #expect(dated.map(\.secondaryText) == ["v/eta_d1 n=ETA–1"], """
            the dated row must cite the number the index stores: \
            \(block.rows.map { "\($0.text) | \($0.secondaryText ?? "-")" })
            """)
        #expect(block.rows.map(\.text).contains("v/d373a n=373a"), "the undated row beside it")
    }

    @Test("Sources, persons and thematic rows name the printed number; an unnumbered document reads \"Unnumbered (id)\"")
    func referenceTokens() async {
        let record = { (id: String) in
            CollectionGeneratedBlocks.SourceRecord(
                volumeId: Self.volume, documentId: id, repository: nil, recordGroup: "59",
                lotFile: "63 D 351", seriesName: nil, rawText: "Lot 63 D 351",
                citationEra: "lot_file")
        }
        let source = NumberedBlockSource(
            numbers: Self.numbers,
            sources: [record("d373a"), record("eta_d1"), record("d710a-1")],
            mentions: ["d373", "d373a", "eta_d1"].map {
                .init(identityKey: "r1", name: "Seward", description: nil, role: nil,
                      volumeId: Self.volume, documentId: $0)
            },
            tags: [.init(name: "Slave trade", documents: Self.docs(["d373a", "eta_d1"]))])

        let sources = await CollectionGeneratedBlocks.resolve(
            type: .archivalSources, documents: Self.docs(["d373a", "eta_d1", "d710a-1"]),
            dataSource: source)
        #expect(sources.rows.map(\.text).contains("Document 373a"), "\(sources.rows.map(\.text))")
        #expect(sources.rows.map(\.text).contains("Document ETA–1"), "\(sources.rows.map(\.text))")
        #expect(sources.rows.map(\.text).contains("Unnumbered (d710a-1)"), """
            a document the volume prints without a number reads "Unnumbered (id)", never "Document <id>" (#1493): \
            \(sources.rows.map(\.text))
            """)

        let persons = await CollectionGeneratedBlocks.resolve(
            type: .personsIndex, documents: Self.docs(["d373", "d373a", "eta_d1"]), dataSource: source)
        #expect(persons.rows.first?.secondaryText == "Documents 373, 373a, ETA–1",
                "\(String(describing: persons.rows.first?.secondaryText))")

        let thematic = await CollectionGeneratedBlocks.resolve(
            type: .thematicIndex, documents: Self.docs(["d373a", "eta_d1"]), dataSource: source)
        #expect(thematic.rows.map(\.text) == ["Slave trade", "Document 373a", "Document ETA–1"],
                "\(thematic.rows.map(\.text))")
    }

    /// #1493, the owner's decision D5: a document the volume prints WITHOUT a number — its `@n` the editors' bracketed
    /// description — reads "Unnumbered (d710a-1)" in every generated block's list, where it used to read as its id
    /// dressed as a number ("Document d710a-1", "Documents 12, d710a-1"). One fixture per rule the list applies:
    /// - an indent-1 row (Sources, Thematic Index) is the label alone, with no "Document" before it;
    /// - a Persons list keeps "Document"/"Documents" when it names at least one number, and drops the word when every
    ///   document it names is unnumbered — "Documents Unnumbered (…)" would say nothing true;
    /// - a collection spanning volumes names the volume inside the parentheses, after the id;
    /// - a document whose number this device does not know (no number stored, an id that is not one) is NOT called
    ///   unnumbered, which would be false — it keeps the form it had.
    @Test("An unnumbered document reads \"Unnumbered (id)\" in every generated list (#1493)")
    func unnumberedDocumentsReadAsUnnumbered() async {
        let potsdam = CitableDocumentNumberTests.potsdamN
        let numbers = Self.numbers.merging(["v/d710a-2": potsdam, "w/d12": "12", "w/d710a-1": potsdam]) { $1 }
        let mention = { (volume: String, id: String, person: String) in
            CollectionGeneratedBlocks.PersonMention(identityKey: person, name: person, description: nil, role: nil,
                                                    volumeId: volume, documentId: id)
        }
        let source = NumberedBlockSource(
            numbers: numbers,
            sources: [CollectionGeneratedBlocks.SourceRecord(
                volumeId: Self.volume, documentId: "d710a-1", repository: nil, recordGroup: "59",
                lotFile: "63 D 351", seriesName: nil, rawText: "Lot 63 D 351", citationEra: "lot_file")],
            mentions: [mention("v", "d373", "Byrnes"), mention("v", "d710a-1", "Byrnes"),
                       mention("v", "d710a-1", "Stalin"), mention("v", "d710a-2", "Stalin"),
                       mention("v", "d710a-1", "Truman")],
            tags: [.init(name: "Potsdam", documents: Self.docs(["d710a-1", "appB"]))])

        let sources = await CollectionGeneratedBlocks.resolve(
            type: .archivalSources, documents: Self.docs(["d710a-1"]), dataSource: source)
        #expect(sources.rows.map(\.text).contains("Unnumbered (d710a-1)"), "\(sources.rows.map(\.text))")
        #expect(!sources.rows.map(\.text).contains { $0.contains("Document d710a-1") }, "\(sources.rows.map(\.text))")

        let persons = await CollectionGeneratedBlocks.resolve(
            type: .personsIndex, documents: Self.docs(["d373", "d710a-1", "d710a-2"]), dataSource: source)
        let lists = Dictionary(uniqueKeysWithValues: persons.rows.map { ($0.text, $0.secondaryText ?? "") })
        #expect(lists["Byrnes"] == "Documents 373, Unnumbered (d710a-1)", "a mixed list keeps its word: \(lists)")
        #expect(lists["Stalin"] == "Unnumbered (d710a-1), Unnumbered (d710a-2)",
                "a list of unnumbered documents only drops \"Documents\": \(lists)")
        #expect(lists["Truman"] == "Unnumbered (d710a-1)", "one unnumbered document drops \"Document\": \(lists)")

        let thematic = await CollectionGeneratedBlocks.resolve(
            type: .thematicIndex, documents: Self.docs(["d710a-1", "appB"]), dataSource: source)
        #expect(thematic.rows.map(\.text) == ["Potsdam", "Unnumbered (d710a-1)", "Document appB"], """
            an unnumbered document reads "Unnumbered (id)", and one whose number this device does not know keeps its \
            id: \(thematic.rows.map(\.text))
            """)

        let spanning = await CollectionGeneratedBlocks.resolve(
            type: .archivalSources,
            documents: [(volumeId: "v", documentId: "d710a-1"), (volumeId: "w", documentId: "d12"),
                        (volumeId: "w", documentId: "d710a-1")],
            dataSource: NumberedBlockSource(numbers: numbers, sources: ["v/d710a-1", "w/d12", "w/d710a-1"].map {
                let parts = $0.split(separator: "/").map(String.init)
                return CollectionGeneratedBlocks.SourceRecord(
                    volumeId: parts[0], documentId: parts[1], repository: nil, recordGroup: "59",
                    lotFile: "63 D 351", seriesName: nil, rawText: "Lot 63 D 351", citationEra: "lot_file")
            }))
        let spanningRows = spanning.rows.map(\.text)
        #expect(spanningRows.contains("Unnumbered (d710a-1, v)") && spanningRows.contains("Unnumbered (d710a-1, w)"),
                "across volumes the volume goes inside the parentheses, after the id: \(spanningRows)")
        #expect(spanningRows.contains("Document 12 (w)"), "a numbered document keeps its form: \(spanningRows)")
    }
}
#endif

// MARK: - InAppCitationNumberTests (#1491)

/// The app's in-app citation routes cite a document the way its exports do: through
/// `CitableDocumentNumber.resolve` (#1491).
///
/// Until #1491 the exports resolved the number (#1406) and the in-app routes — the reader's Copy
/// Citation and its share, BibTeX, RIS and Zotero rows, the Mac citation and share popovers, and
/// the Research-notes Markdown export — passed the stored `@n` straight to the formatter. So the
/// 217 documents `frus1945Berlinv02` prints without a number were cited in the app as "…,
/// Document [Unnumbered document following Document 710 (#1)]." and in an export of the same
/// document with no number; and the in-app form, pasted back into Citation Lookup, read 710 and
/// found d710, a different document.
///
/// Every test drives a real route — the view model, the exporter, or (for the Mac-only popovers,
/// which no iOS test host compiles) the source of the one builder every Mac route calls. The
/// package's FRUSCoreKitTests compiles the kit's half: the caption rules and the initializer check.
@Suite("In-app citations of an unnumbered document (#1491)")
@MainActor
struct InAppCitationNumberTests {

    #if !SWIFT_PACKAGE // the reader's view model, the exporters, AppState and the Mac popovers are the app's
    /// A reader's document entry in the fixture volume.
    static func entry(_ documentId: String, number: String?) -> DocumentBrowserEntry {
        DocumentBrowserEntry(documentId: documentId, volumeId: PrintedDocumentNumberExportTests.volumeId,
                             documentNumber: number, header: "Joint Chiefs of Staff Minutes")
    }

    /// The reader's view model over `entry`, with the bundled manifest's `frus1865p1` row.
    static func viewModel(_ entry: DocumentBrowserEntry) throws -> DocumentViewModel {
        DocumentViewModel(entry: entry, volumeEntry: try PrintedDocumentNumberExportTests.manifestEntry(),
                          parser: FRUSDocumentParser())
    }

    /// Every in-app artifact the reader's view model builds, as text.
    static func artifacts(_ vm: DocumentViewModel) throws -> [(name: String, text: String)] {
        let item = try #require(vm.zoteroItem(tags: [], notes: []))
        return [("Copy Citation", try #require(vm.formattedCitation)),
                ("plain Copy Citation", try #require(vm.plainTextFormattedCitation)),
                ("BibTeX", try #require(vm.bibtexCitation)),
                ("RIS", try #require(vm.risCitation)),
                ("Zotero", RISExporter().export(zoteroItem: item))]
    }

    @Test("The reader's citation routes cite the unnumbered document with no number, from the entry's number or the parsed one")
    func readerRoutesCiteNoDescription() throws {
        // The entry carries the stored number (a document opened from Browse or Search)…
        let fromEntry = try Self.viewModel(Self.entry("d710a-1", number: CitableDocumentNumberTests.potsdamN))
        // …or carries none and the parse supplies it (a cross-reference tap).
        let fromParse = try Self.viewModel(Self.entry("d710a-1", number: nil))
        fromParse.resolvedDocumentNumber = CitableDocumentNumberTests.potsdamN
        for (route, vm) in [("entry", fromEntry), ("parse", fromParse)] {
            let built = try Self.artifacts(vm)
            #expect(built.count == 5)
            for (name, text) in built {
                #expect(!text.contains("Unnumbered"), "\(route) \(name) cites the description: \(text)")
            }
            // The number-less form ends at the publication clause, in whichever style the reader
            // chose (`CitationStyle.current`, which another suite may be switching meanwhile):
            // "(…, 1866)." in history.state.gov and Chicago form, "…, 1866." in Turabian's.
            let citation = try #require(vm.formattedCitation)
            #expect(citation.hasSuffix("1866).") || citation.hasSuffix("1866."),
                    "\(route): the number-less form ends at the publication clause: \(citation)")
            #expect(!citation.contains("Document"), "\(route): \(citation)")
        }
    }

    /// The round trip the issue predicted from reading the parser: the in-app citation printed
    /// "Document [Unnumbered document following Document 710 (#1)]", whose first "Document <digits>"
    /// is 710, so Citation Lookup took it for document 710 — a different document.
    @Test("The reader's citation of the unnumbered document, pasted into Citation Lookup, names no document number")
    func inAppCitationDoesNotReadAsAnotherDocument() throws {
        let vm = try Self.viewModel(Self.entry("d710a-1", number: CitableDocumentNumberTests.potsdamN))
        let citation = try #require(vm.plainTextFormattedCitation)
        #expect(CitationParser().parse(citation).documentNumber == nil, "\(citation)")
    }

    /// One fixture per rule of `CitableDocumentNumber`: a printed number is cited as printed, and
    /// with none stored the id stands in only where it spells the number — as every export does.
    /// The first two are controls. The third is not: on `v2` a reader's citation of a document for
    /// which neither the entry nor the parse held a number printed no number at all, and since
    /// #1491 its id stands in ("Document 12") on Copy Citation, BibTeX, RIS and Zotero, as rule 3
    /// has had every export do since #1406. Measured: the unstored case failed on `v2`, once per
    /// artifact, and the other two passed.
    @Test("Numbered documents keep their numbers on the reader's routes, and an id that spells one stands in")
    func numberedDocumentsKeepTheirNumbers() throws {
        let lettered = try Self.viewModel(Self.entry("d373a", number: "373a"))
        let supplement = try Self.viewModel(Self.entry("eta_d1", number: "ETA–1"))
        let unstored = try Self.viewModel(Self.entry("d12", number: nil))
        for (vm, number) in [(lettered, "373a"), (supplement, "ETA–1"), (unstored, "12")] {
            for (name, text) in try Self.artifacts(vm) {
                #expect(text.contains("Document \(number)"), "\(name) lost Document \(number): \(text)")
            }
        }
    }

    /// The Research-notes Markdown export's front matter cites the noted document through the real
    /// index and the real exporter.
    @Test("A research note's Markdown export cites the unnumbered document with no number")
    func researchNoteExportCitesNoDescription() async throws {
        let dir = PrintedDocumentNumberExportTests.tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let (pipeline, _) = try await PrintedDocumentNumberExportTests.indexedPipeline(in: dir)
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let unnumbered = ResearchNote(documentId: "d710a-1", volumeId: PrintedDocumentNumberExportTests.volumeId,
                                      bodyText: "Potsdam.")
        let lettered = ResearchNote(documentId: "d373a", volumeId: PrintedDocumentNumberExportTests.volumeId,
                                    bodyText: "Seward.")
        context.insert(unnumbered)
        context.insert(lettered)
        let appState = AppState()
        appState.indexingPipeline = pipeline
        let exports = await ResearchDataExporter.markdownExports(notes: [unnumbered, lettered], tags: [],
                                                                 appState: appState)
        let potsdam = try #require(exports.first { $0.id == unnumbered.id }).content
        let seward = try #require(exports.first { $0.id == lettered.id }).content
        #expect(potsdam.contains(PrintedDocumentNumberExportTests.publication),
                "the note's front matter carries a citation at all: \(potsdam)")
        #expect(!potsdam.contains("Unnumbered"), "\(potsdam)")
        #expect(seward.contains("Document 373a"), "control: \(seward)")
    }

    /// The Mac citation and share popovers build every artifact — the formatted citation and its
    /// share message, BibTeX, RIS and Zotero — through `DocumentExportSupport.docMeta`, which the
    /// iOS test host cannot compile (`SupportingViews.swift` is macOS-only), so its source is read:
    /// that builder resolves the number, and the popover's "Document no." row shows the same one.
    @Test("The Mac popovers' one metadata builder, and their Document no. row, resolve the number")
    func macPopoversResolveTheNumber() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/App/SupportingViews.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        let builder = try #require(CitationLookupViewWiringTests.body(
            after: "static func docMeta(entry: DocumentBrowserEntry, documentNumber: String?) -> FRUSDocumentMetadata",
            in: source))
        #expect(builder == "{ FRUSDocumentMetadata(citing: entry, printedNumber: documentNumber ?? entry.documentNumber) }",
                "\(builder)")
        // Every Mac citation artifact goes through that builder: no other site builds the metadata.
        #expect(source.ranges(of: "FRUSDocumentMetadata(").count == 1,
                "SupportingViews builds FRUSDocumentMetadata \(source.ranges(of: "FRUSDocumentMetadata(").count) times")
        let cited = try #require(CitationLookupViewWiringTests.body(
            after: "private var citedDocumentNumber: String?", in: source))
        #expect(cited == "{ CitableDocumentNumber.resolve(printed: effectiveDocumentNumber, documentId: entry.documentId) }",
                "\(cited)")
        #expect(source.contains("if let docNum = citedDocumentNumber {"))
        #expect(!source.contains("if let docNum = effectiveDocumentNumber {"))
    }
    #endif

    // MARK: Captions (#1491 review round 1)

    /// The rules the captions call. A caption names a document by the number its citation prints;
    /// one the volume prints without a number reads "Unnumbered (d710a-1)" (the owner's decision D5)
    /// — never its bracketed `@n`, which every one of these captions printed until review round 1
    /// ("Doc [Unnumbered document following Document 710 (#1)] · frus1945Berlinv02" above a
    /// citation with no number); and with nothing stored, each falls back as it always did.
    @Test("A caption names an unnumbered document \"Unnumbered (id)\", and a numbered one by the number its citation prints")
    func captionsNameAnUnnumberedDocument() {
        let potsdam = CitableDocumentNumberTests.potsdamN
        #expect(CitableDocumentNumber.isUnnumbered(printed: potsdam))
        #expect(!CitableDocumentNumber.isUnnumbered(printed: "373a"))
        #expect(!CitableDocumentNumber.isUnnumbered(printed: nil), "nothing stored says nothing")
        #expect(!CitableDocumentNumber.isUnnumbered(printed: "  "))
        #expect(CitableDocumentNumber.unnumberedLabel(documentId: "d710a-1") == "Unnumbered (d710a-1)")
        // The form a list spanning volumes prints, its two values placed by position.
        #expect(CitableDocumentNumber.unnumberedLabel(documentId: "d710a-1", volumeId: "frus1945Berlinv02")
                == "Unnumbered (d710a-1, frus1945Berlinv02)")

        // "Doc N" captions: the popover, the Mac reader's previous/next and position, Mac Search.
        #expect(CitableDocumentNumber.captionLabel(printed: potsdam, documentId: "d710a-1") == "Unnumbered (d710a-1)")
        #expect(CitableDocumentNumber.captionLabel(printed: "12", documentId: "d12") == "Doc 12")
        #expect(CitableDocumentNumber.captionLabel(printed: "ETA–1", documentId: "eta_d1") == "Doc ETA–1")
        #expect(CitableDocumentNumber.captionLabel(printed: "151 ", documentId: "d151") == "Doc 151")
        #expect(CitableDocumentNumber.captionLabel(printed: nil, documentId: "d373a") == "Doc 373a",
                "with nothing stored, an id that spells the number gives it, as the citation does")
        #expect(CitableDocumentNumber.captionLabel(printed: nil, documentId: "eta_d1") == "Doc eta_d1",
                "with nothing stored and no number in the id, the caption names the id, as before")
        #expect(CitableDocumentNumber.captionLabel(printed: nil, documentId: "d710a-1") == "Doc d710a-1",
                "nothing stored, so nothing says the volume prints no number")

        // The Mac reader's header.
        #expect(CitableDocumentNumber.headerLabel(printed: potsdam, documentId: "d710a-1") == "Unnumbered (d710a-1)")
        #expect(CitableDocumentNumber.headerLabel(printed: "475", documentId: "d475") == "Document 475")
        #expect(CitableDocumentNumber.headerLabel(printed: "151 ", documentId: "d151") == "Document 151")

        #if !SWIFT_PACKAGE // MacDocumentTitle and BrowserViewModel are the app's
        // The Mac standalone window's toolbar centre.
        #expect(MacDocumentTitle.principalLabel(volumeLabel: "Potsdam · 1945 Berlin v02", documentNumber: potsdam,
                                                documentId: "d710a-1")
                == "Potsdam · 1945 Berlin v02 · Unnumbered (d710a-1)")
        #expect(MacDocumentTitle.principalLabel(volumeLabel: "Potsdam · 1945 Berlin v02", documentNumber: "710",
                                                documentId: "d710")
                == "Potsdam · 1945 Berlin v02 · Doc 710")

        // The breadcrumb's document crumb.
        let unnumbered = DocumentBrowserEntry(documentId: "d710a-1", volumeId: "frus1945Berlinv02",
                                              documentNumber: potsdam, header: "Joint Chiefs of Staff Minutes")
        #expect(BrowserViewModel.BrowserLevel.document(unnumbered).breadcrumbLabel == "Unnumbered (d710a-1)")
        let numbered = DocumentBrowserEntry(documentId: "d710", volumeId: "frus1945Berlinv02",
                                            documentNumber: "710", header: "Joint Chiefs of Staff Minutes")
        #expect(BrowserViewModel.BrowserLevel.document(numbered).breadcrumbLabel == "Doc. 710")
        #endif
    }

    #if !SWIFT_PACKAGE // reads the app's Mac views
    /// The Mac-only captions — the citation popover's identity line, the Mac reader's header and the
    /// previous/next buttons and position beneath it, and the Mac Search row — call the rules above,
    /// all but the header by way of `MacDocumentTitle` since L165, which has none for a section of a
    /// volume (`MacChromeHonestyTests.aSectionIsNamedByItsHeading`).
    /// The iOS test host compiles none of their files, so their source is read, each scoped to its
    /// own view; a caption still printing the stored number, `"Doc \(…documentNumber…)"`, fails.
    @Test("The Mac captions call the caption rules rather than printing the stored number")
    func macCaptionsCallTheRules() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        func source(_ path: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
        }
        let body = { (anchor: String, path: String) throws -> String in
            try #require(CitationLookupViewWiringTests.body(after: anchor, in: try source(path)), "\(path): \(anchor)")
        }

        let popover = try source("FRUSExplorer/App/SupportingViews.swift")
        let popoverBody = try body("struct CitationPopoverView: View", "FRUSExplorer/App/SupportingViews.swift")
        #expect(popoverBody.contains("MacDocumentTitle.numberCaption(stored: effectiveDocumentNumber, documentId: entry.documentId)"),
                "\(popoverBody)")
        #expect(!popover.contains("Text(\"Doc \\("), "SupportingViews still prints a stored number after \"Doc\"")

        let header = try body("private var documentIdentityView: some View", "FRUSExplorer/App/MacDocumentView.swift")
        #expect(header.contains("Text(CitableDocumentNumber.headerLabel(printed: docNum, documentId: shown.documentId))"),
                "\(header)")
        #expect(!header.contains("Document \\("), "\(header)")
        let navigation = try body("private var volumeNavigationView: some View", "FRUSExplorer/App/MacDocumentView.swift")
        for page in ["prev", "shown", "next"] {
            #expect(navigation.contains("MacDocumentTitle.pageLabel(for: \(page))"), "\(page): \(navigation)")
        }
        #expect(try source("FRUSExplorer/App/MacDocumentTitle.swift").contains(
            "CitableDocumentNumber.captionLabel(printed: $0, documentId: documentId)"),
                "the number on the buttons, in the popover and on the Search row no longer goes through captionLabel")
        #expect(!navigation.contains("Doc \\("), "\(navigation)")
        // Since L38 (F2) the place is the window's title and the centre the head, so the number
        // reaches the title through `MacDocumentTitle.windowTitle(for:volume:)`.
        #expect(try source("FRUSExplorer/App/MacDocumentView.swift").contains(
            ".navigationTitle(MacDocumentTitle.windowTitle(for: shownEntry,"),
                "the window's title goes through MacDocumentTitle, whose rule is tested above")
        #expect(try source("FRUSExplorer/App/MacDocumentTitle.swift").contains(
            "return principalLabel(volumeLabel: volumeTag, documentNumber: documentNumber, documentId: documentId)"),
                "the title's number goes through principalLabel, whose rule is tested above")

        let row = try body("private struct SearchResultRow: View", "FRUSExplorer/App/SearchSheet.swift")
        #expect(row.contains("MacDocumentTitle.numberCaption(stored: result.documentNumber, documentId: result.documentId)"),
                "\(row)")
        #expect(!row.contains("Doc \\("), "\(row)")
    }
    #endif

    /// `FRUSDocumentMetadata` builds from an entry only through `init(citing:printedNumber:)`. The
    /// initializer that passed `entry.documentNumber` to the formatter unresolved — the route
    /// #1491 retired, left with no caller — is deleted, so a new caller cannot reach for it and
    /// cite the bracketed `@n` again (review round 1).
    @Test("No FRUSDocumentMetadata initializer takes an entry's stored number unresolved")
    func noUnresolvedEntryInitializer() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSCoreKit/Citation/CitationFormatter.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        #expect(source.contains("public init(citing entry: DocumentBrowserEntry, printedNumber: String?)"),
                "the resolving initializer is gone: the check is vacuous")
        #expect(source.ranges(of: "entry: DocumentBrowserEntry").count == 1,
                "CitationFormatter.swift declares another initializer from an entry")
        #expect(!source.contains("documentNumber: entry.documentNumber"))
    }
}

// MARK: - A chapter is not a document (decision 1155)

/// A chapter isn't cited as a document (decision 1155, the owner's answer 747).
///
/// Every document of the corpus carries its number in the TEI, as its division's `@n`. For one that carries none, a
/// volume a reader adds from a file, the index and the reader take the number that opens the heading. Until decision
/// 1155 they took it from a chapter's heading as well: *7. The President's Log at Tehran* is chapter 7 of the
/// Conferences at Cairo and Tehran, and was cited as Document 7, which is a message from Stalin to Roosevelt. Thirty
/// chapters of six volumes were numbered so, 21 of them in the Paris Peace Conference's volume XIII.
///
/// Version history:
///   1.0 — 2026-12-22: L171 (index version 81)
@Suite("A chapter isn't cited as a document (decision 1155)")
@MainActor
struct ChapterCitationTests {

    static let volumeId = "frus1943CairoTehran"

    /// The volume's chapter 7, with its first document and one that carries no `@n`, which no volume of the corpus
    /// holds. The chapter has a row of its own because its heading has a footnote (index version 70).
    static let volumeXML = """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
          <div type="chapter" xml:id="ch7">
            <head>7. The President’s Log at Tehran, November 27–December 2, 1943<note n="1" xml:id="ch7fn1">For the portion of the Log preceding November 27, 1943, see <hi rend="italic">ante</hi>, <ref target="#pg_293">p. 293</ref>.</note></head>
            <div type="document" subtype="historical-document" xml:id="d353" n="353">
              <head>Log of the Trip</head>
              <p>Saturday, November 27th.</p>
            </div>
            <div type="document" subtype="historical-document" xml:id="annex">
              <head>12. The Chargé in Iran (Dreyfus) to the Secretary of State</head>
              <p>Body.</p>
            </div>
          </div>
        </body></text></TEI>
        """

    /// A folder of a test's own, which it removes.
    private static func temporaryFolder() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("chapter-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// Indexes the fixture into a fresh database under `dir`.
    private static func indexedPipeline(in dir: URL) async throws -> IndexingPipeline {
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try Data(volumeXML.utf8).write(to: volumes.appendingPathComponent("\(volumeId).xml"))
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: dbURL),
                                            databaseURL: dbURL, volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume(volumeId)
        return pipeline
    }

    /// Every citation the exports build for `entry`, in each style and in BibTeX and RIS, from the number it holds.
    private static func citations(of entry: DocumentBrowserEntry) throws -> [(name: String, text: String)] {
        let manifestEntry = try #require(try testManifestEntries().first { $0.volumeId == volumeId })
        let volume = FRUSVolumeMetadata(manifestEntry)
        let document = FRUSDocumentMetadata(citing: entry, printedNumber: entry.documentNumber)
        let url = "https://history.state.gov/historicaldocuments/\(volumeId)/\(entry.documentId)"
        return CitationStyle.allCases.map { style in
            (name: style.rawValue, text: style.makeFormatter().format(document: document, volume: volume))
        } + [
            (name: "BibTeX", text: BibtexExporter().export(volumeId: volumeId, document: document, volume: volume,
                                                          year: "1961", url: url)),
            (name: "RIS", text: RISExporter().export(document: document, volume: volume, year: "1961", url: url)),
        ]
    }

    @Test("The index stores no number for a chapter, and a document's own")
    func theIndexStoresNoNumberForAChapter() async throws {
        let dir = try Self.temporaryFolder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let pipeline = try await Self.indexedPipeline(in: dir)
        let stored = try await pipeline.documents(forVolume: Self.volumeId)
        let chapter = try #require(stored.first { $0.documentId == "ch7" }, "the chapter's heading and note are a row")
        #expect(chapter.header == "7. The President’s Log at Tehran, November 27–December 2, 1943")
        #expect(chapter.documentNumber == nil, "chapter 7 is stored as Document \(chapter.documentNumber ?? "")")
        #expect(stored.first { $0.documentId == "d353" }?.documentNumber == "353")
        #expect(stored.first { $0.documentId == "annex" }?.documentNumber == "12",
                "a document with no @n still takes the number that opens its heading")
    }

    @Test("Chapter 7 of the Tehran volume is cited with no document number, in each style, BibTeX and RIS")
    func aChapterIsCitedWithNoDocumentNumber() async throws {
        let dir = try Self.temporaryFolder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let pipeline = try await Self.indexedPipeline(in: dir)
        let chapter = try #require(try await pipeline.document(forDocumentId: "ch7", inVolume: Self.volumeId))
        for (name, text) in try Self.citations(of: chapter) {
            #expect(!text.contains("Document 7") && !text.contains("doc. 7"), "\(name): \(text)")
        }
        // A control: the chapter's first document keeps its number in all five.
        let log = try #require(try await pipeline.document(forDocumentId: "d353", inVolume: Self.volumeId))
        for (name, text) in try Self.citations(of: log) {
            #expect(text.contains("Document 353") || text.contains("doc. 353"), "\(name): \(text)")
        }
    }

    @Test("A pasted citation of Document 7 doesn't open chapter 7")
    func aDocumentNumberFindsNoChapter() async throws {
        let dir = try Self.temporaryFolder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let pipeline = try await Self.indexedPipeline(in: dir)
        let found = try await pipeline.document(forDocumentNumber: "7", inVolume: Self.volumeId)
        #expect(found == nil, "Document 7 opens \(found?.documentId ?? "")")
        #expect(try await pipeline.document(forDocumentNumber: "353", inVolume: Self.volumeId)?.documentId == "d353")
    }
}
