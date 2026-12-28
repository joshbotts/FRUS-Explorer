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

import SwiftUI

/// What the series views' cards ask of the window they sit in (row L79): a row's document, named,
/// and the doors out of the map, which the map's window owns (`SemanticMapSpikeView`), as it owns its
/// own card's Open.
///
/// Version history:
///   1.0 — 2026-12-01 (row L79): initial implementation
struct SeriesCardActions {
    /// A row's document, named, or `nil` for a row the bundled index cannot name.
    var document: (Int) -> SeriesCardDocument?
    /// Opens a document in the reader, where the map's own card opens one.
    var open: (SeriesCardDocument) -> Void
    /// Opens Analytics' Chronology on the widest range it still draws by day around a day.
    var openChronology: (Int32) -> Void
    /// Opens a document's cross-reference graph.
    var openGraph: (SeriesCardDocument) -> Void
}

/// A document as a series card names it: by its volume and its id (decision 370), as the map's card
/// names one, since the files carry no document's heading.
///
/// Version history:
///   1.0 — 2026-12-01 (row L79): initial implementation
///   1.1 — 2026-12-03 (row L93): a list names it by its volume's topic, uncut, and tag apart, so a row cuts the topic
///          once and keeps the tag (the sitting's A3); the reader opens it under its heading (`SeriesMapsReaderEntry`,
///          D1), and only the cross-reference graph takes the card's entry (``graphEntry``)
///   1.2 — 2026-12-28 (row L189, the owner's answer 760): the name historians use, which the graph's card gives with the
///          volume (``known``)
struct SeriesCardDocument: Identifiable, Equatable {
    /// The document's row in the series maps.
    let row: Int
    /// Its volume.
    let volumeID: String
    /// Its id within the volume.
    let documentID: String
    /// Its volume's topic, uncut (`VolumeLabels.distilledVolumeLabelParts`), or `""` for a volume with none or one the
    /// manifest does not know.
    let topic: String
    /// Its volume's tag, or its volume's id where the manifest does not know it: never cut.
    let tag: String
    /// A card's headline for it: the volume's title and the id, as the map's card heads one.
    let headline: String
    /// Whether its volume is on this device, so the reader opens it.
    let isOnDevice: Bool
    /// The name historians use for it (`SeriesDocumentNames`), or `nil` for one that has none. The graph's card gives it with
    /// the volume; the timeline's, as the map's own card, names every document by its volume.
    var known: SeriesDocumentName? = nil

    /// The row.
    var id: Int { row }

    /// What a list's line keeps whole after the topic (`SeriesDocumentNameLine`): the volume's tag and the document's
    /// id, as the graph's labels name a document.
    var labelTail: String { tag + " · " + documentID }

    /// The entry the cross-reference graph's window opens with, named by the card's headline. The reader's entry is
    /// ``SeriesMapsReaderEntry``'s, under the document's heading.
    var graphEntry: DocumentBrowserEntry {
        DocumentBrowserEntry(documentId: documentID, volumeId: volumeID, documentNumber: nil,
                             header: headline, dateline: nil, sourceNote: nil)
    }
}

/// The reader's entry for a document opened from the map's window: the series cards' *Open* and the map card's
/// *Open Document* (row L93, the sitting's D1).
///
/// **It carries the document's heading as the index stores it**, as Browse and Search open a document, so the Mac
/// window's centre (`MacDocumentPrincipalTitle`) names it as they do. Until L93 it carried the card's headline, the
/// volume's title and the id, and the centre read "Foreign Relations of the United States, 1961–1963, Volume II, Vi…"
/// for 1961-63 v2 d309; L89 (#2146) had mended the collections' openers, the same fault, the same way. A document
/// whose heading the index does not hold, its volume not indexed on this device, opens with none, which every reader
/// names by the document's id, as L89's rule does.
///
/// Version history:
///   1.0 — 2026-12-03 (row L93): initial implementation
enum SeriesMapsReaderEntry {

    /// The entry for a document.
    /// - Parameters:
    ///   - volumeID: Its volume.
    ///   - documentID: Its id within the volume.
    ///   - heading: Its heading as the index stores it, or `nil` where the index does not hold it.
    /// - Returns: The entry, its heading trimmed, or none.
    static func entry(volumeID: String, documentID: String, heading: String?) -> DocumentBrowserEntry {
        DocumentBrowserEntry(documentId: documentID, volumeId: volumeID, documentNumber: nil,
                             header: heading?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
                             dateline: nil, sourceNote: nil)
    }
}

// MARK: - The chronology's card

/// The chronology's card (row L79): the day a tap picked, the documents dated to it, the scope's
/// first, each opened from the list, and Analytics' Chronology around the day.
///
/// **A tap picks a day, not a document** (the owner's answer of 2026-12-01): a column counts a day's
/// documents, so the card lists them. A strip gives a day less than a point, so the card steps to the
/// day before or after that carries a document, and the reader lands on the day meant.
///
/// Version history:
///   1.0 — 2026-12-01 (row L79): initial implementation
///   1.1 — 2026-12-04 (row L100): at a compact width its list is as tall as its rows, up to about four
///          (``SeriesCardListHeight``)
///   1.2 — 2026-12-06 (row L120): its list is laid out whole, so on the Mac a scroll to its end lands there
struct SeriesDayCard: View {

    /// The views' model, which holds the selected day.
    let model: SeriesViewsModel
    /// The window's doors.
    let actions: SeriesCardActions

    /// The height of the list's rows, which a compact width's list is no taller than (row L100).
    @State private var rowsHeight: CGFloat? = nil

    /// The card's identifier, which the UI tests find it by.
    static let identifier = "seriesMaps.dayCard"
    /// Its Chronology button's.
    static let chronologyIdentifier = "seriesMaps.dayCard.chronology"

    var body: some View {
        if let day = model.selectedDay, let documents = model.dayDocuments {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: SeriesMapsExport.dayName(day))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Button { model.stepDay(forward: false) } label: { Image(systemName: "chevron.left") }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(String(localized: "seriesMaps.card.day.previous",
                                                   defaultValue: "Previous day with documents"))
                    Button { model.stepDay(forward: true) } label: { Image(systemName: "chevron.right") }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(String(localized: "seriesMaps.card.day.next",
                                                   defaultValue: "Next day with documents"))
                    Button { model.clearDay() } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "semanticMap.selection.dismiss", defaultValue: "Dismiss"))
                }
                Text(verbatim: countLine(documents))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ScrollView {
                    // Laid out whole (row L120): on the Mac a lazy stack counts the rows it has not drawn by the ones
                    // it has, and a cycle of jumps and drags to the foot of the scroll bar stopped up to 8 points short
                    // of a day's last row. A day holds 81 documents at most, which cost about 40 ms more to lay out as
                    // the card opens.
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(documents.inScope, id: \.self) { row in documentRow(row) }
                        if !documents.others.isEmpty {
                            Text(String(localized: "seriesMaps.card.day.outside", defaultValue: "Outside the scope"))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.top, 4)
                            ForEach(documents.others, id: \.self) { row in documentRow(row) }
                        }
                    }
                    // As wide as the card, as the lazy stack was: a stack is only as wide as its widest row.
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rowsHeight = $0 }
                }
                .modifier(SeriesCardListHeight(regular: SeriesCardListHeight.day, rowsHeight: rowsHeight))
                Button(String(localized: "seriesMaps.card.day.openChronology", defaultValue: "Open in Chronology")) {
                    actions.openChronology(day)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityIdentifier(Self.chronologyIdentifier)
                Text(String(localized: "seriesMaps.card.day.chronologyNote",
                            defaultValue: "Chronology lists the documents in the volumes on this device, by day, around this one."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            .frame(maxWidth: 340)
            .padding(12)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(Self.identifier)
        }
    }

    /// How many documents the day holds, and how many of them the scope does.
    private func countLine(_ documents: SeriesSelection.DayDocuments) -> String {
        let total = String(format: String(localized: "seriesMaps.card.day.count %@",
                                          defaultValue: "%@ dated to this day"),
                           CountCopy.documents(documents.all.count))
        guard model.scopeFlags != nil else { return total }
        return total + " · " + String(format: String(localized: "seriesMaps.card.day.inScope %@",
                                                     defaultValue: "%@ in scope"),
                                      documents.inScope.count.formatted())
    }

    /// One of the day's documents: its name, and Open when its volume is on this device.
    @ViewBuilder
    private func documentRow(_ row: Int) -> some View {
        if let document = actions.document(row) {
            SeriesCardDocumentRow(document: document, open: actions.open)
        }
    }
}

// MARK: - The graph's card

/// The cross-reference graph's card (row L79): the document a tap picked, Open, its own
/// cross-reference graph, and the documents it cites and that cite it at the first hop, each of which
/// a tap selects in turn.
///
/// **The lists are the series', and the graph they open is the device's.** The first hop comes from
/// the bundled links, which name every document, downloaded or not. The cross-reference graph reads
/// a document's own citations from the device's index, and completes only the citations from other
/// volumes from the bundled edge index (#262), so for a volume not on this device it shows fewer
/// links than these lists, and the card says so.
///
/// Version history:
///   1.0 — 2026-12-01 (row L79): initial implementation
///   1.1 — 2026-12-03 (row L93): its lists name a document with the volume's topic cut once and the tag kept whole
///   1.2 — 2026-12-04 (row L100): at a compact width its lists are as tall as their rows, up to about four
///          (``SeriesCardListHeight``)
///   1.3 — 2026-12-06 (row L120): its lists are laid out whole, so on the Mac a scroll to their end lands there
///   1.4 — 2026-12-28 (row L189, the owner's answer 760): a document by the name historians use, over its volume's title, and
///          in the lists before its volume's tag
struct SeriesDocumentCard: View {

    /// The views' model, which holds the selected document.
    let model: SeriesViewsModel
    /// The window's doors.
    let actions: SeriesCardActions

    /// The height of the lists' rows, which a compact width's list is no taller than (row L100).
    @State private var rowsHeight: CGFloat? = nil

    /// The card's identifier, which the UI tests find it by.
    static let identifier = "seriesMaps.documentCard"
    /// Its graph button's.
    static let graphIdentifier = "seriesMaps.documentCard.graph"

    var body: some View {
        if let row = model.selectedGraphRow, let document = actions.document(row), let hop = model.firstHop {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: document.known?.title ?? document.headline)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                    Spacer(minLength: 12)
                    Button { model.clearGraphSelection() } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "semanticMap.selection.dismiss", defaultValue: "Dismiss"))
                }
                if document.known != nil {
                    Text(verbatim: document.headline)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Text(verbatim: "\(document.volumeID) · \(document.documentID)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                HStack(spacing: 8) {
                    if document.isOnDevice {
                        Button(String(localized: "semanticMap.selection.open", defaultValue: "Open Document")) {
                            actions.open(document)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                    Button(String(localized: "seriesMaps.card.graph.open", defaultValue: "Cross-Reference Graph")) {
                        actions.openGraph(document)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .accessibilityIdentifier(Self.graphIdentifier)
                }
                if !document.isOnDevice {
                    Text(String(localized: "seriesMaps.card.graph.notOnDevice",
                                defaultValue: "This volume is not on this device, so its cross-reference graph shows only the documents in other volumes that cite it."))
                        .font(.caption)
                        .foregroundStyle(FRUSTheme.warningText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ScrollView {
                    // Laid out whole, as the day's card's list is (row L120): lazily, a cycle of jumps and drags to its
                    // end stopped 5 points short of the last of 3 cited and 161 citing documents, the most one
                    // direction holds.
                    VStack(alignment: .leading, spacing: 4) {
                        hopSection(title: String(format: String(localized: "seriesMaps.card.graph.cites %@",
                                                                defaultValue: "Cites %@"),
                                                 CountCopy.documents(hop.cites.count)),
                                   neighbours: hop.cites)
                        hopSection(title: String(format: String(localized: "seriesMaps.card.graph.citedBy %@",
                                                                defaultValue: "Cited by %@"),
                                                 CountCopy.documents(hop.citedBy.count)),
                                   neighbours: hop.citedBy)
                    }
                    // As wide as the card, as the lazy stack was: a stack is only as wide as its widest row.
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rowsHeight = $0 }
                }
                .modifier(SeriesCardListHeight(regular: SeriesCardListHeight.firstHop, rowsHeight: rowsHeight))
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            .frame(maxWidth: 340)
            .padding(12)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(Self.identifier)
        }
    }

    /// One direction of the first hop: its title, and its documents, each a tap away from selection.
    @ViewBuilder
    private func hopSection(title: String, neighbours: [SeriesSelection.Neighbour]) -> some View {
        Text(verbatim: title)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.top, 4)
        ForEach(neighbours, id: \.self) { neighbour in
            if let document = actions.document(neighbour.row) {
                Button {
                    model.selectGraphRow(neighbour.row)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Rectangle()
                            .fill(neighbour.kind == .footnote ? SeriesGraphKey.footnoteColour : SeriesGraphKey.textColour)
                            .frame(width: 10, height: 2)
                            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                        SeriesDocumentNameLine(onTheGraph: document)
                            .font(.caption)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityValue(neighbour.kind == .footnote ? SeriesGraphKey.footnoteText : SeriesGraphKey.textText)
            }
        }
    }
}

extension SeriesDocumentNameLine {

    /// A document in the graph's card's lists: by the name historians use and its year where it has one, and otherwise by its
    /// volume's topic; then its volume's tag and its id, which are never cut.
    /// - Parameter document: The document.
    init(onTheGraph document: SeriesCardDocument) {
        if let known = document.known {
            self.init(topic: known.name, tail: String(known.year) + " · " + document.labelTail, separator: ", ")
        } else {
            self.init(topic: document.topic, tail: document.labelTail)
        }
    }
}

// MARK: - A card's list's height

/// A series card's list's height (row L100): as L79 built it on an iPad and the Mac, about ten rows, and at a compact
/// width as tall as its rows, up to about four. At a compact width the card stands under its view in the controls'
/// place (`SemanticMapSpikeView.compactSeriesCard`), so every point the list takes is a point the view gives up: on an
/// iPhone SE (3rd generation) the timeline has about 175 points, and a list kept at four rows for a day of one
/// document left three of them empty. The list scrolls for the rest, as it did. A scroll view takes the height it is
/// offered, so the rows' own height is measured (`rowsHeight`) and the frame is no taller.
///
/// Version history:
///   1.0 — 2026-12-04 (row L100): initial implementation, with the rows' height read out in a DEBUG build
///          (`rowsReadoutIdentifier`)
struct SeriesCardListHeight: ViewModifier {

    /// The day's list's height on an iPad and the Mac.
    static let day: CGFloat = 200
    /// The first hop's lists' height on an iPad and the Mac.
    static let firstHop: CGFloat = 240
    /// Either list's greatest height at a compact width: about four rows of the lists' caption.
    static let compact: CGFloat = 96
    /// The identifier of the list's readout in a DEBUG build (row L100): an element over the list, whose frame is the
    /// list's and whose value is its rows' height, by which `SeriesMapsViewsTests` requires the list no shorter than
    /// its rows. The frames XCUI gives the rows themselves ran 9 points above a list that held them whole.
    static let rowsReadoutIdentifier = "seriesMaps.debug.cardRows"

    /// The height at a regular width.
    let regular: CGFloat
    /// The height of the list's rows, once measured: at a compact width the list is no taller.
    let rowsHeight: CGFloat?

    #if os(iOS)
    /// The width the card is laid out at: an iPhone, and an iPad window narrowed, are compact.
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    /// The list's greatest height: at a compact width its rows', up to `compact`, and at a regular one `regular`.
    private var maximumHeight: CGFloat {
        #if os(iOS)
        return horizontalSizeClass == .compact ? min(rowsHeight ?? Self.compact, Self.compact) : regular
        #else
        return regular
        #endif
    }

    #if DEBUG
    /// The readout's value: the rows' height to a tenth of a point, or `unmeasured` until it is measured.
    /// - Parameter height: The rows' height, once measured.
    /// - Returns: The value `SeriesMapsViewsTests` reads.
    static func rowsReadout(_ height: CGFloat?) -> String {
        height.map { String(format: "%.1f", $0) } ?? "unmeasured"
    }
    #endif

    func body(content: Content) -> some View {
        content
            .frame(maxHeight: maximumHeight)
            #if DEBUG
            .overlay {
                Color.clear
                    .allowsHitTesting(false)
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: "Rows"))
                    .accessibilityValue(Text(verbatim: Self.rowsReadout(rowsHeight)))
                    .accessibilityIdentifier(Self.rowsReadoutIdentifier)
            }
            #endif
    }
}

// MARK: - A document's row

/// A document in a card's list: its name, and Open when its volume is on this device, or that it is not.
///
/// Version history:
///   1.0 — 2026-12-01 (row L79): initial implementation
///   1.1 — 2026-12-03 (row L93): its name cuts the volume's topic at its end and keeps the tag and the id whole
struct SeriesCardDocumentRow: View {
    /// The document.
    let document: SeriesCardDocument
    /// The window's Open.
    let open: (SeriesCardDocument) -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            SeriesDocumentNameLine(topic: document.topic, tail: document.labelTail)
                .font(.caption)
            Spacer(minLength: 4)
            if document.isOnDevice {
                Button(String(localized: "seriesMaps.card.row.open", defaultValue: "Open")) { open(document) }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
            } else {
                Text(String(localized: "seriesMaps.card.row.notOnDevice", defaultValue: "Not on this device"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
