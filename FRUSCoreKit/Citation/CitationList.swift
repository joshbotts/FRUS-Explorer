// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation

// MARK: - CitationList

/// A working corpus's documents as a list of citations: a CSV for a spreadsheet, a BibTeX file for LaTeX or a reference manager,
/// or an RIS file for Zotero or EndNote (row L195, the owner's answers 755 and 1032 to 1034).
///
/// ## The order
/// By volume and then by number, as a bibliography goes. A page to which the volume gives no number, such as a chapter's opening,
/// comes after its volume's numbered documents.
///
/// ## What each document has
/// - **In the CSV,** a row: its volume in short, its title, its number, its day, its last day where it covers more than one, its
///   citation in the reader's style, and its address on history.state.gov.
/// - **In the other two,** the record that a collection's file has for it (`BibtexExporter`, `RISExporter`), without tags or notes.
///   A corpus is only its documents, and the file may be for someone else.
///
/// ## A document that isn't indexed here
/// The index is where a title and a date come from. Without them it's cited by its volume and its number, which its id gives
/// (``CitableDocumentNumber``), and its record is titled with the number alone. A line at the top says how many there are.
///
/// ## The lines at the top
/// The CSV begins with the corpus's name, where it came from and when it was saved, each on a line that R and pandas can be told to
/// leave out (`ChartInspectorData.csvMethodLines(_:)`). The BibTeX file has the same lines as comments. **The RIS file has none:**
/// the format has no comment, and Zotero refuses a file with more than four lines before its first record. Zotero names its new
/// collection after the file.
///
/// Foundation alone. The host gives the catalogue's volumes and the index's answers, so the web edition can write the same files.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
public struct CitationList: Sendable {

    // MARK: The files

    /// The three kinds of file.
    ///
    /// The raw value is what the log of exports keeps (`ExportHistoryEntry.format`). It reads as it is, since an app that doesn't
    /// know the kind shows it so.
    ///
    /// Version history:
    ///   1.0 — 2026-12-31 (row L195): initial implementation
    public enum Format: String, CaseIterable, Identifiable, Sendable {
        /// A table, for a spreadsheet, R or pandas.
        case csv = "Citations (CSV)"
        /// Records for LaTeX, and for a reference manager that reads BibTeX.
        case bibTeX = "Citations (BibTeX)"
        /// Records for Zotero, EndNote and the like.
        case ris = "Citations (RIS)"

        public var id: String { rawValue }

        /// The file's extension, with no dot.
        public var fileExtension: String {
            switch self {
            case .csv: "csv"
            case .bibTeX: "bib"
            case .ris: "ris"
            }
        }

        /// The menu's item.
        public var menuTitle: String {
            switch self {
            case .csv: String(localized: "citationList.format.csv", defaultValue: "CSV…")
            case .bibTeX: String(localized: "citationList.format.bibtex", defaultValue: "BibTeX…")
            case .ris: String(localized: "citationList.format.ris", defaultValue: "RIS…")
            }
        }

        /// What the file is for, under the item's name.
        public var purpose: String {
            switch self {
            case .csv: String(localized: "citationList.format.csv.purpose", defaultValue: "For a spreadsheet")
            case .bibTeX: String(localized: "citationList.format.bibtex.purpose", defaultValue: "For LaTeX or a reference manager")
            case .ris: String(localized: "citationList.format.ris.purpose", defaultValue: "For Zotero or EndNote")
            }
        }

        /// The kind as History names it.
        public var recordedName: String {
            switch self {
            case .csv: String(localized: "citationList.recorded.csv", defaultValue: "Citations (CSV)")
            case .bibTeX: String(localized: "citationList.recorded.bibtex", defaultValue: "Citations (BibTeX)")
            case .ris: String(localized: "citationList.recorded.ris", defaultValue: "Citations (RIS)")
            }
        }
    }

    // MARK: What the index gives

    /// What the index holds of a document that a citation needs.
    ///
    /// Version history:
    ///   1.0 — 2026-12-31 (row L195): initial implementation
    public struct Document: Equatable, Sendable {
        /// Its heading, as the index stores it.
        public let header: String
        /// Its dateline, or `nil`.
        public let dateline: String?
        /// The number the volume prints for it, or `nil`.
        public let printedNumber: String?
        /// Whether it's an editorial note.
        public let isEditorialNote: Bool
        /// The first day of its dates, `yyyy-MM-dd`, or `nil` for a page with none.
        public let firstDay: String?
        /// The last day of its dates.
        public let lastDay: String?

        /// A document from the index's values.
        public init(header: String, dateline: String?, printedNumber: String?, isEditorialNote: Bool, firstDay: String?, lastDay: String?) {
            self.header = header
            self.dateline = dateline
            self.printedNumber = printedNumber
            self.isEditorialNote = isEditorialNote
            self.firstDay = firstDay
            self.lastDay = lastDay
        }
    }

    // MARK: The list

    private let corpus: WorkingCorpusSource
    private let style: CitationStyle
    private let volumes: [String: VolumeManifestEntry]
    private let appVersion: String
    private let date: Date
    private let locale: Locale
    private let timeZone: TimeZone

    /// How many documents the list holds, each once.
    public let count: Int
    /// The corpus's volumes in the list's order, each with its documents.
    private let runs: [(volumeId: String, documentIds: [String])]

    /// The list of a corpus's documents.
    ///
    /// - Parameters:
    ///   - corpus: The corpus, its name as its lists show it.
    ///   - style: The style of the CSV's citations, which the reader chose.
    ///   - volumes: The catalogue's entry for each of its volumes, by id.
    ///   - appVersion: The app's version, which the lines at the top give.
    ///   - date: When the file is made.
    ///   - locale: The locale that writes the days and groups the counts.
    ///   - timeZone: The time zone the days are read in.
    public init(of corpus: WorkingCorpusSource, style: CitationStyle, volumes: [String: VolumeManifestEntry], appVersion: String,
                date: Date, locale: Locale = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent) {
        self.corpus = corpus
        self.style = style
        self.volumes = volumes
        self.appVersion = appVersion
        self.date = date
        self.locale = locale
        self.timeZone = timeZone
        var byVolume: [String: [String]] = [:]
        for key in Set(corpus.documentKeys) {
            guard let key = DocumentKey(compositeString: key) else { continue }
            byVolume[key.volumeId, default: []].append(key.documentId)
        }
        runs = byVolume.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
        count = byVolume.values.reduce(0) { $0 + $1.count }
    }

    /// The volumes that the corpus's documents are in, for the host to look up in its catalogue.
    public static func volumeIds(of corpus: WorkingCorpusSource) -> Set<String> {
        Set(corpus.documentKeys.compactMap { DocumentKey(compositeString: $0)?.volumeId })
    }

    // MARK: Writing it

    /// The file.
    ///
    /// The index is asked a volume at a time, and what it gives of one is let go before the next.
    ///
    /// - Parameters:
    ///   - format: The kind of file.
    ///   - read: Asks the index for the documents given. One it doesn't hold has no answer.
    /// - Returns: The file's bytes.
    /// - Throws: What `read` throws, so that a file made from half an answer is never saved, and `CancellationError`.
    public func file(_ format: Format, reading read: @Sendable ([DocumentKey]) async throws -> [DocumentKey: Document]) async throws -> Data {
        let formatter = style.makeFormatter()
        var records: [String] = []
        records.reserveCapacity(count)
        var missing = 0, volumesOfTheMissing = 0
        for run in runs {
            try Task.checkCancellation()
            let found = try await read(run.documentIds.map { DocumentKey(volumeId: run.volumeId, documentId: $0) })
            let entry = volumes[run.volumeId]
            let volume = entry.map { FRUSVolumeMetadata($0) }
            let lines = run.documentIds.map { Line(volumeId: run.volumeId, documentId: $0, document: found[DocumentKey(volumeId: run.volumeId, documentId: $0)]) }
            let missingHere = lines.count { $0.document == nil }
            missing += missingHere
            if missingHere > 0 { volumesOfTheMissing += 1 }
            for line in lines.sorted(by: { $0.place < $1.place }) {
                switch format {
                case .csv: records.append(line.row(entry: entry, volume: volume, formatter: formatter))
                case .bibTeX:
                    records.append(BibtexExporter().export(zoteroItem: line.record(in: volume), volumeId: line.volumeId, documentId: line.documentId))
                case .ris: records.append(RISExporter().export(zoteroItem: line.record(in: volume)))
                }
            }
        }
        let heading = heading(missing: missing, inVolumes: volumesOfTheMissing)
        switch format {
        case .csv:
            let table = [Self.columns.map(ChartInspectorData.escapeCSV).joined(separator: ",")] + records
            return ChartInspectorData.csvFile((ChartInspectorData.csvMethodLines(heading) + table).joined(separator: "\n") + "\n")
        case .bibTeX:
            // BibTeX takes an at sign for the start of an entry wherever it stands, a comment included.
            let comments = heading.map { "% " + $0.split(whereSeparator: \.isNewline).joined(separator: " ").replacingOccurrences(of: "@", with: "(at)") }
            return Data((comments.joined(separator: "\n") + "\n\n" + records.joined(separator: "\n\n") + "\n").utf8)
        case .ris:
            return Data((records.joined(separator: "\n\n") + "\n").utf8)
        }
    }

    // MARK: The lines at the top

    /// The CSV's columns.
    static var columns: [String] {
        [String(localized: "citationList.column.volume", defaultValue: "Volume"),
         String(localized: "citationList.column.title", defaultValue: "Title"),
         String(localized: "citationList.column.document", defaultValue: "Document"),
         String(localized: "citationList.column.date", defaultValue: "Date"),
         String(localized: "citationList.column.lastDate", defaultValue: "Last date"),
         String(localized: "citationList.column.citation", defaultValue: "Citation"),
         String(localized: "citationList.column.address", defaultValue: "Address")]
    }

    /// What the file says of itself: the corpus's name, where it came from, when it was saved, how many documents it has, how many
    /// of them the index doesn't hold, and what made the file.
    ///
    /// - Parameters:
    ///   - missing: How many documents the index doesn't hold.
    ///   - volumes: How many volumes those are in.
    /// - Returns: The lines.
    func heading(missing: Int, inVolumes volumes: Int) -> [String] {
        var lines = [String(format: String(localized: "citationList.heading.corpus %@", defaultValue: "Working corpus: %@"), corpus.name)]
        if let origin {
            lines.append(String(format: String(localized: "citationList.heading.from %@", defaultValue: "From: %@"), origin))
        }
        if let saved = corpus.capturedAt {
            lines.append(String(format: String(localized: "citationList.heading.saved %@", defaultValue: "Saved: %@"), day(saved)))
        }
        lines.append(String(format: String(localized: "citationList.heading.documents %@ %@", defaultValue: "Documents: %1$@, in %2$@"),
                            count.formatted(.number.locale(locale)), CountCopy.volumes(runs.count, locale: locale)))
        if missing > 0 {
            lines.append(CountCopy.phrase(
                missing,
                one: String(localized: "citationList.heading.notIndexed.one %@",
                            defaultValue: "Not indexed on this device: %1$@ of these documents. It is cited by volume and number, with no title or date."),
                many: String(localized: "citationList.heading.notIndexed %@ %@",
                             defaultValue: "Not indexed on this device: %1$@ of these documents, in %2$@. They are cited by volume and number, with no title or date."),
                then: [CountCopy.volumes(volumes, locale: locale)], locale: locale))
        }
        lines.append(String(format: String(localized: "citationList.heading.made %@ %@", defaultValue: "Made with FRUS Explorer %1$@ on %2$@"),
                            appVersion, day(date)))
        return lines
    }

    /// Where the corpus came from, as it says so itself, with a search's words after the search's name and before what narrowed it
    /// or cut it short: Search results for “Berlin” — the highest-scoring 15,000 of 16,273 matches. One saved from a saved search,
    /// or from a collection that follows one, is named by that search, whose words it doesn't repeat.
    private var origin: String? {
        let described = corpus.sourceDescription?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let words = QueryQuoting.quotable(corpus.sourceQuery?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        guard !described.isEmpty else { return words.isEmpty ? nil : "“\(words)”" }
        guard !words.isEmpty, !WorkingCorpusSetSave.describesASet(described) else { return described }
        func with(_ words: String, after source: String) -> String {
            String(format: String(localized: "citationList.heading.from.search %@ %@", defaultValue: "%1$@ for “%2$@”"), source, words)
        }
        let results = String(localized: "corpus.save.source.search", defaultValue: "Search results")
        let meaning = WorkingCorpusProvenance.meaningSearch.components(separatedBy: " —").first ?? ""
        for search in [results, meaning] where !search.isEmpty && described.hasPrefix(search) {
            let rest = described.dropFirst(search.count)
            if rest.isEmpty || rest.hasPrefix(" (") || rest.hasPrefix(" —") { return with(words, after: search) + rest }
        }
        // A list made of two searches names one of them itself.
        return with(words, after: described)
    }

    /// A day in full, as every file the app makes writes one: October 21, 2026.
    private func day(_ date: Date) -> String { AnalyticsProvenance.dayText(of: date, locale: locale, timeZone: timeZone) }

    // MARK: One document

    /// One document of the list, with what the index holds of it.
    private struct Line {
        let volumeId: String
        let documentId: String
        /// What the index holds, or `nil`.
        let document: Document?
        /// The number to cite, or `nil` for a page that has none.
        let number: String?
        /// Its heading with its spaces evened out, or none.
        let header: String
        /// Where it stands among its volume's.
        let place: Place

        init(volumeId: String, documentId: String, document: Document?) {
            self.volumeId = volumeId
            self.documentId = documentId
            self.document = document
            number = CitableDocumentNumber.resolve(printed: document?.printedNumber, documentId: documentId)
            header = document?.header.split(whereSeparator: \.isWhitespace).joined(separator: " ") ?? ""
            place = Place(number: number, document: DocumentPlace(volumeId: volumeId, documentId: documentId))
        }

        private var address: String { FRUSCanonicalURL.string(volumeId: volumeId, documentId: documentId) }

        /// The document as the citation formatters read one.
        private var metadata: FRUSDocumentMetadata {
            FRUSDocumentMetadata(documentId: documentId, documentNumber: number, header: header, dateline: document?.dateline)
        }

        /// The CSV's row.
        ///
        /// The title leaves out the number that opens it, which has a column. A volume that the catalogue doesn't have is named by
        /// its id, and its document cited by the two ids, as a collection's file cites one.
        func row(entry: VolumeManifestEntry?, volume: FRUSVolumeMetadata?, formatter: any CitationFormatter) -> String {
            let words = DocumentHeadingReading.splitNumber(header).words
            let first = document?.firstDay.map { String($0.prefix(10)) } ?? ""
            let last = document?.lastDay.map { String($0.prefix(10)) } ?? ""
            return [
                entry.map(WorkingCorpusDerivation.volumeName) ?? volumeId, words.isEmpty ? header : words, number ?? "", first,
                last == first ? "" : last,
                volume.map { CitationPlainText.plain(formatter.format(document: metadata, volume: $0)) } ?? "\(volumeId)/\(documentId)", address,
            ].map(ChartInspectorData.escapeCSV).joined(separator: ",")
        }

        /// The record that a collection's file has for it. With no heading to give, its title is its number, or where it has none
        /// the last part of its address.
        func record(in volume: FRUSVolumeMetadata?) -> ZoteroJSONExporter.Item {
            let unknown = FRUSVolumeMetadata(title: volumeId, editors: [], generalEditor: nil, publicationDate: "", publicationPlace: "", publisher: "")
            let year = volume.flatMap { FRUSVolumeMetadata.firstYear(in: $0.publicationDate) }.map(String.init) ?? "n.d."
            var item = ZoteroJSONExporter.makeItem(document: metadata, volume: volume ?? unknown, year: year, url: address,
                                                   isEditorialNote: document?.isEditorialNote ?? false)
            if header.isEmpty { item.title = number.map { "Document \($0)" } ?? documentId }
            // What isn't known of the volume is left out, and not written blank.
            if volume == nil { item.date = nil; item.place = nil; item.publisher = nil }
            return item
        }
    }

    /// Where a document stands in its volume's part of the list: by the number in its number, then as every list of a volume's
    /// documents has it (`DocumentPlace`), and a page with no number after all of them.
    private struct Place: Comparable {
        let isUnnumbered: Bool
        let number: Int
        let document: DocumentPlace

        init(number: String?, document: DocumentPlace) {
            isUnnumbered = number == nil
            self.number = number.flatMap { Int($0.prefix { "0"..."9" ~= $0 }) } ?? .max
            self.document = document
        }

        static func < (first: Place, second: Place) -> Bool {
            if first.isUnnumbered != second.isUnnumbered { return second.isUnnumbered }
            return first.number == second.number ? first.document < second.document : first.number < second.number
        }
    }
}

// MARK: - The index, for a list of citations

extension IndexingPipeline {

    /// What the index holds of the documents given that a list of citations needs (``CitationList/file(_:reading:)``).
    ///
    /// Its dates and its rows are one read (``beginReading()``). So where another connection is writing their volume, a document
    /// has the date and the title of one moment.
    ///
    /// - Parameter keys: The documents.
    /// - Returns: The ones it holds.
    /// - Throws: What reading the index throws.
    public func citedDocuments(_ keys: [DocumentKey]) async throws -> [DocumentKey: CitationList.Document] {
        try beginReading()
        defer { endReading() }
        let dates = try dateMetadataByDocumentKey(keys.map { ($0.volumeId, $0.documentId) })
        return try await Dictionary(uniqueKeysWithValues: candidateRecords(forKeys: keys).map { key, record in
            let days = dates[key.compositeString]
            return (key, CitationList.Document(
                header: record.header, dateline: record.dateline, printedNumber: record.documentNumber,
                isEditorialNote: record.isEditorialNote, firstDay: days?.dateISO, lastDay: days?.dateISOMax))
        })
    }
}

extension SearchService {

    /// The same, asked as a search is (row L199): beside the pipeline where there is a reader, so that a list of citations doesn't
    /// wait while the pipeline groups the index's people (``IndexingPipeline/citedDocuments(_:)``).
    func citedDocuments(_ keys: [DocumentKey]) async throws -> [DocumentKey: CitationList.Document] {
        try await asking { try await $0.citedDocuments(keys) }
    }
}
