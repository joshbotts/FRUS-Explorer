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

import MetalKit
import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// The series' cross-reference graph beside the semantic map (#2119, row L76): every link from one
/// printed document to another, at the whole series' layout, the documents coloured by the map's
/// lens.
///
/// **A scope keeps its documents and its links bright and fades the rest to ground**, as the map's
/// scope does, and the layout never moves: a link that leaves the scope or enters it is drawn
/// dimmer, which shows what a subseries cites outside itself. The points and the links are drawn in
/// one Metal pass by the map's own renderer, the links under the points and added together, so that
/// the editors' footnotes brighten where they gather (`SemanticMapRenderer.setLinks`).
///
/// The labels name the most-cited documents in scope by the name historians use (row L189, the owner's answer 760;
/// `SeriesDocumentNames`), and one that has none as the map's selection card names a document, by its volume's title and its
/// id (decision 370).
///
/// **A tap selects the document nearest it** (row L79), as a tap on the map does, and its card lists
/// the documents it cites and that cite it (`SeriesDocumentCard`).
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-01 (row L79): a tap selects a document, ringed where it is drawn, and its card is a
///          sibling of the surface, as the map's is
///   1.2 — 2026-12-01 (row L80): in DEBUG, the graph camera's place at the top trailing corner, which the UI test
///          reads for a set's frame on the graph
///   1.3 — 2026-12-01 (row L81): in DEBUG, how many documents the graph marks, under the camera's place
///   1.4 — 2026-12-03 (row L93): the labels are placed by the kit's rule and drawn as one layer with the figure's,
///          lines joining a label set beside its documents, and each document's topic cut once beside its tag
///   1.5 — 2026-12-04 (row L100): at a compact width the map's window draws the document's card under the view, in
///          the controls' place, where it covered most of a phone's graph (`showsCard`)
///   1.6 — 2026-12-28 (row L189, the owner's answer 760): the names historians use; and its line and its key can be the
///          page's to show, where at the largest text sizes the key covered most of a phone's graph (`showsLineAndKey`,
///          #2380)
struct SeriesGraphView: View {

    /// The views' model, which holds the graph's renderer.
    let model: SeriesViewsModel
    /// A volume's topic, uncut, and its tag (`SeriesGraphLabels.volumeLabelParts(for:)`), when the manifest knows the
    /// volume: the full title is the export's, and on a label it truncated to "Foreign Relations o…".
    let volumeLabel: (String) -> VolumeLabelParts?
    /// The window's doors, which the selection card opens.
    let actions: SeriesCardActions
    /// Whether the view draws the document's card over its foot: at a regular width. At a compact width the map's
    /// window draws it under the view, in the controls' place, so it covers none of the graph (row L100).
    var showsCard = true
    /// Whether the line under the graph and the key over its corner are drawn. Where the page folds what stands under a map,
    /// both are in the sheet that the folded line opens (row L189, #2380).
    var showsLineAndKey = true

    /// The reader's text size, at which the labels are measured.
    @Environment(\.dynamicTypeSize) private var textSize
    /// The surface's size, which places the labels.
    @State private var surfaceSize = CGSize.zero
    /// The drag's translation so far.
    @State private var pan = CGSize.zero
    /// The pinch's magnification so far.
    @State private var zoom: Double = 1

    /// The view's identifier, which the UI tests find it by.
    static let identifier = "seriesMaps.graph"
    /// The line under it.
    static let captionIdentifier = "seriesMaps.graph.caption"
    #if DEBUG
    /// The DEBUG readout of the graph camera's place, which the UI tests find it by (row L80).
    static let cameraReadoutIdentifier = "seriesMaps.debug.graphCamera"
    /// The DEBUG readout of how many documents the graph marks (row L81).
    static let markersReadoutIdentifier = "seriesMaps.debug.graphMarkers"
    #endif

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                SeriesGraphSurface(model: model)
                    .overlay { labelOverlay }
                    .overlay { selectionMarker }
                    // Before the unavailable overlay, as the map places its own: the representation replaces what it
                    // wraps, and wrapping the overlay would leave VoiceOver no word that the graph cannot be drawn.
                    .accessibilityRepresentation { accessibilityList }
                    .overlay { unavailableOverlay }
                    .onGeometryChange(for: CGSize.self) { $0.size } action: { surfaceSize = $0 }
                    // L79: before the drag, so a tap is a tap and a drag is still a pan, as on the map.
                    .gesture(
                        SpatialTapGesture()
                            .onEnded { value in
                                model.selectGraphDocument(at: value.location, size: surfaceSize)
                            })
                    .gesture(
                        DragGesture(minimumDistance: 1)
                            .onChanged { value in
                                model.pan(by: CGSize(width: value.translation.width - pan.width,
                                                     height: value.translation.height - pan.height))
                                pan = value.translation
                            }
                            .onEnded { _ in pan = .zero })
                    .gesture(
                        MagnifyGesture()
                            .onChanged { value in
                                model.zoom(by: Float(value.magnification / zoom))
                                zoom = value.magnification
                            }
                            .onEnded { _ in zoom = 1 })
                if showsLineAndKey {
                    SeriesGraphKey()
                        .padding(SeriesGraphKey.margin)
                        .allowsHitTesting(false)
                }
                #if DEBUG
                // L80: where the graph's camera looks, which a UI test cannot read from the Metal surface: a set's
                // frame on the graph is checked by it (`SemanticMapReaderSetScopeTests`), as the map's by its own.
                // L81: and how many documents the graph marks.
                VStack(alignment: .trailing, spacing: 2) {
                    Text(verbatim: SemanticMapSpikeView.cameraReadout(model.graphCamera))
                        .accessibilityIdentifier(Self.cameraReadoutIdentifier)
                    Text(verbatim: SemanticMapSpikeView.markersReadout(model.markedDocumentCount))
                        .accessibilityIdentifier(Self.markersReadoutIdentifier)
                }
                .font(.caption2.monospacedDigit())
                .padding(6)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 6))
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .topTrailing)
                .allowsHitTesting(false)
                #endif
                // A SIBLING of the gestured surface, as the map's card is, so its buttons take their own
                // taps: as an overlay on the surface the map's Open highlighted and opened nothing. At a compact
                // width the card is not here (`showsCard`, row L100).
                if showsCard {
                    SeriesDocumentCard(model: model, actions: actions)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                }
            }
            if showsLineAndKey, let maps = model.maps {
                Text(verbatim: SeriesMapsExport.graphSummary(
                    links: maps.links, linkedDocuments: model.groups?.linkedDocuments ?? 0, mask: model.linkMask))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                    .accessibilityIdentifier(Self.captionIdentifier)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Self.identifier)
    }

    /// A ring on the selected document, drawn where the document is, as the map draws its own.
    @ViewBuilder
    private var selectionMarker: some View {
        if let position = model.selectedGraphPosition {
            GeometryReader { proxy in
                Circle()
                    .strokeBorder(.white, lineWidth: 2)
                    .frame(width: 18, height: 18)
                    .shadow(color: .black.opacity(0.8), radius: 3)
                    .position(SemanticMapLabelLayout.project(position, camera: model.graphCamera, size: proxy.size))
            }
            .allowsHitTesting(false)
        }
    }

    /// The most-cited documents' names, where the graph draws them, as the figure draws them.
    private var labelOverlay: some View {
        GeometryReader { proxy in
            SeriesGraphLabelLayer(labels: SeriesGraphLabels.labels(model: model, size: proxy.size, drawsKey: showsLineAndKey,
                                                                    textSize: textSize, volumeLabel: volumeLabel))
        }
        .allowsHitTesting(false)
    }

    /// What the view shows while the series maps load, or why it cannot draw them.
    @ViewBuilder
    private var unavailableOverlay: some View {
        if let message = model.unavailable {
            ContentUnavailableView(
                SemanticMapCopy.unavailableTitle,
                systemImage: "point.3.connected.trianglepath.dotted",
                description: Text(message))
            .background(.regularMaterial)
        } else if model.maps == nil {
            ProgressView {
                Text(String(localized: "seriesMaps.pending", defaultValue: "Loading the series maps…"))
            }
            .controlSize(.large)
            .padding(24)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    /// The graph for VoiceOver: the line under it, and the documents it names, most cited first.
    private var accessibilityList: some View {
        VStack(alignment: .leading) {
            if let maps = model.maps {
                Text(verbatim: SeriesMapsExport.graphSummary(
                    links: maps.links, linkedDocuments: model.groups?.linkedDocuments ?? 0, mask: model.linkMask))
                    .accessibilityAddTraits(.isHeader)
            }
            ForEach(SeriesGraphLabels.named(model: model, volumeLabel: volumeLabel), id: \.row) { named in
                Text(verbatim: named.name + ". " + named.citedBy)
            }
        }
    }
}

/// The graph's key: what the two colours of line are, as the website's image keys them.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-01 (row L79): the two colours and their words as constants, which the selection
///          card's lists mark each link with
///   1.2 — 2026-12-05 (row L100): its box in the graph, measured as a label is (``box``), which the labels keep clear
///          of, and the numbers it is drawn by named, so the box and the drawing are one measure
///   1.3 — 2026-12-28 (row L189, #2380): off the graph's dark ground too, in the sheet of a folded page (``isOnGround``)
struct SeriesGraphKey: View {
    /// Whether it is drawn on the graph's dark ground, or on a page's.
    var isOnGround = true

    /// A footnote's link.
    static let footnoteColour = Color(red: 0.55, green: 0.62, blue: 0.78)
    /// A link in an editorial note or the text.
    static let textColour = Color(red: 1.00, green: 0.74, blue: 0.30)
    /// What a footnote's colour means.
    static var footnoteText: String {
        String(localized: "seriesMaps.graph.key.footnote", defaultValue: "In a footnote")
    }
    /// What the text's colour means.
    static var textText: String {
        String(localized: "seriesMaps.graph.key.text", defaultValue: "In an editorial note or other text")
    }
    /// The space the screen and the figure keep around the key in the graph's top leading corner, in points.
    static let margin: CGFloat = 12
    /// The space inside the key's box, around its lines, in points.
    private static let inset: CGFloat = 8
    /// The space between its two lines, in points.
    private static let lineSpacing: CGFloat = 4
    /// A line's swatch, in points.
    private static let swatchWidth: CGFloat = 18
    /// The space between a swatch and its words, in points.
    private static let swatchSpacing: CGFloat = 6

    /// The key's box in the graph's frame, in points, which the graph's labels keep clear of (row L100): its two lines
    /// measured in the caption font as a label's are, with the room SwiftUI draws a caption wider than the platform
    /// measures it (`SeriesGraphLabels.widthSlack`). Drawn over the graph's corner, the key had lain on the names
    /// placed there, on an iPhone SE (3rd generation) two of them at the whole series.
    static var box: CGRect { box(at: nil) }

    /// That box at a text size, or at the reader's when `nil`: a figure is drawn at the standard one whatever the reader's
    /// (row L189).
    static func box(at textSize: DynamicTypeSize?) -> CGRect {
        let lines = [footnoteText, textText].map { SeriesGraphLabels.textSize($0, weight: .regular, at: textSize) }
        let words = (lines.map(\.width).max() ?? 0) + SeriesGraphLabels.widthSlack
        return CGRect(x: margin, y: margin, width: inset + swatchWidth + swatchSpacing + words + inset,
                      height: inset + lines.map(\.height).reduce(0, +) + lineSpacing + inset)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.lineSpacing) {
            entry(colour: Self.footnoteColour, text: Self.footnoteText)
            entry(colour: Self.textColour, text: Self.textText)
        }
        .padding(isOnGround ? Self.inset : 0)
        .background(Color.black.opacity(isOnGround ? 0.45 : 0), in: RoundedRectangle(cornerRadius: 8))
    }

    /// One line of the key.
    private func entry(colour: Color, text: String) -> some View {
        HStack(spacing: Self.swatchSpacing) {
            Rectangle().fill(colour).frame(width: Self.swatchWidth, height: 2)
            Text(verbatim: text)
                .font(.caption2)
                .foregroundStyle(isOnGround ? Color(white: 0.85) : Color.secondary)
        }
    }
}

/// A label on the graph: the documents it names, where its box is, and where the lines from its documents meet it
/// (row L93; `SeriesGraph.LabelLayout`).
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-03 (row L93): a placed box naming one document or several drawn on top of one another, each by its
///          volume's topic, uncut, and tag, and the lines that join it to them where it is set beside them
///   1.2 — 2026-12-28 (row L189, the owner's answer 760): a document by the name historians use, and its year
struct SeriesGraphLabel: Identifiable, Equatable {

    /// One document a label names.
    struct Entry: Equatable {
        /// The document's row.
        let row: Int
        /// Its rank among the scope's most cited, from 1.
        let rank: Int
        /// The name historians use (row L189), or its volume's topic, uncut, or `""` for a volume with none or one the
        /// manifest does not know.
        let topic: String
        /// That name's year, or its volume's tag, or its volume's id where the manifest does not know it: never cut.
        let tag: String
        /// What stands between the two.
        let separator: String
        /// How many documents cite it, after its id where it goes by its volume.
        let detail: String

        /// The name's line, whole.
        var line: String { topic.isEmpty ? tag : topic + separator + tag }
    }

    /// The documents it names, the most cited first.
    let entries: [Entry]
    /// Its box, in points.
    let frame: CGRect
    /// Where each of its documents is drawn, in the entries' order.
    let anchors: [CGPoint]
    /// Where the lines from its documents meet its box, or `nil` for a label above its document.
    let leaderEnd: CGPoint?

    /// The most cited of its documents' row, which identifies it.
    var id: Int { entries.first?.row ?? -1 }
    /// The rows it names.
    var rows: [Int] { entries.map(\.row) }

    /// How its lines sit in its box: against the side a line meets, so the words start where the line ends.
    var alignment: HorizontalAlignment {
        guard let leaderEnd else { return .center }
        return leaderEnd.x <= frame.minX + 0.5 ? .leading : .trailing
    }
}

/// A label's lines, with the map's label treatment: white, over a double shadow. Each document's name is its volume's
/// topic, cut at its end where the label is too narrow, then its tag, which is never cut, as the Cross-Reference
/// matrix's rows keep theirs (#1388); under it, its id and how many documents cite it.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-03 (row L93): a label names each of its documents in two lines, the topic cut once and the tag
///          whole, where the title arrived cut at 40 characters and was cut again in the middle (the sitting's A3)
struct SeriesGraphLabelText: View {
    /// The label.
    let label: SeriesGraphLabel

    var body: some View {
        VStack(alignment: label.alignment, spacing: SeriesGraph.LabelLayout.entrySpacing) {
            ForEach(label.entries, id: \.row) { entry in
                VStack(alignment: label.alignment, spacing: 0) {
                    SeriesDocumentNameLine(topic: entry.topic, tail: entry.tag, separator: entry.separator)
                        .font(.caption2.weight(.medium))
                    Text(verbatim: entry.detail)
                        .font(.caption2)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.9), radius: 2)
        .shadow(color: .black.opacity(0.6), radius: 5)
        .frame(width: label.frame.width, height: label.frame.height,
               alignment: Alignment(horizontal: label.alignment, vertical: .top))
    }
}

/// A document's name on one line: its volume's topic, cut at its end where the line is too narrow, and a tail that is
/// never cut, its volume's tag and, on a card, its id (row L93, the sitting's A3).
///
/// **The separator is the tail's**, never the topic's: as the topic's last characters it went with them when the topic
/// was cut, and the check copy read "The Conference of Berlin (The Potsd…1945 Berlin v2".
///
/// Version history:
///   1.0 — 2026-12-03 (row L93): initial implementation
///   1.1 — 2026-12-28 (row L189): a name and its year, joined by a comma
struct SeriesDocumentNameLine: View {
    /// The volume's topic, uncut, or `""`; or the name historians use for the document.
    let topic: String
    /// What follows it, whole: the volume's tag, and on a card the document's id; or the name's year.
    let tail: String
    /// What stands between them.
    var separator = " · "

    var body: some View {
        HStack(spacing: 0) {
            if !topic.isEmpty {
                Text(verbatim: topic)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            Text(verbatim: topic.isEmpty ? tail : separator + tail)
                .lineLimit(1)
                .fixedSize()
                .layoutPriority(1)
        }
        // One element, the name whole: VoiceOver reads a cut topic whole, and the two texts as one name.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(topic.isEmpty ? tail : topic + separator + tail)
    }
}

/// The graph's labels as one layer: the lines from each named document to its label, a ring on each, and the labels,
/// drawn alike on screen and in the figure (row L93).
///
/// Version history:
///   1.0 — 2026-12-03 (row L93): initial implementation
struct SeriesGraphLabelLayer: View {
    /// The labels, placed in the layer's own points.
    let labels: [SeriesGraphLabel]

    /// A named document's ring's diameter, in points: smaller than the selection's ring, which is 18.
    static let ringDiameter: CGFloat = 7

    var body: some View {
        ZStack(alignment: .topLeading) {
            Path { path in
                for label in labels {
                    guard let end = label.leaderEnd else { continue }
                    for anchor in label.anchors {
                        path.move(to: anchor)
                        path.addLine(to: end)
                    }
                }
            }
            .stroke(Color.white.opacity(0.8), lineWidth: 1)
            .shadow(color: .black.opacity(0.9), radius: 1.5)
            ForEach(labels) { label in
                ForEach(Array(label.anchors.enumerated()), id: \.offset) { _, anchor in
                    Circle()
                        .strokeBorder(Color.white.opacity(0.9), lineWidth: 1.2)
                        .frame(width: Self.ringDiameter, height: Self.ringDiameter)
                        .shadow(color: .black.opacity(0.8), radius: 1.5)
                        .position(anchor)
                }
                SeriesGraphLabelText(label: label)
                    .position(x: label.frame.midX, y: label.frame.midY)
            }
        }
        .allowsHitTesting(false)
    }
}

/// Where the graph's labels go, and what they say.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-03 (row L93): placed by the kit's `SeriesGraph.LabelLayout`, each label measured, so the ten most
///          cited are named where they crowd, and a figure says which ranks it names (the sitting's A2)
///   1.2 — 2026-12-04 (row L100): a label is no wider than two fifths of the frame (``maximumWidth(for:)``), which on a
///          phone cuts the topic sooner and leaves the placing room; an iPad, the Mac and every figure keep 260
///   1.3 — 2026-12-05 (row L100): no label on the key (`SeriesGraphKey.box`), which the screen and the figure draw over
///          the graph's top leading corner, where it had lain on the names placed there
///   1.4 — 2026-12-17 (row L137, #2265): no label on the marker around a small scope's documents, at the size the
///          frame draws it, where a figure made at a phone's graph had set each label inside its document's marker
///   1.5 — 2026-12-28 (row L189, the owner's answer 760): a document by the name historians use, where it has one, over its
///          count alone, so that a phone's graph has room for more of the ten; VoiceOver has its volume and its id as well
@MainActor
enum SeriesGraphLabels {

    /// A document's name on a label, at its widest, in points.
    nonisolated static let maximumWidth: CGFloat = 260

    /// The share of a frame's width a label takes at most (row L100). On an iPhone 17 a 260-point label is two thirds
    /// of the graph's 402 points. At each phone's whole-series frame the share names no fewer of the ten than 260
    /// would, and the most cited among them, which 260 leaves out (`SeriesViewsPhoneTests`, at 402 by 377.7 points on
    /// an iPhone 17 and 375 by 245.5 on an iPhone SE (3rd generation), the frames the UI suite measured; decision 487).
    nonisolated static let maximumShareOfWidth: CGFloat = 0.4

    /// The widest a label by the name historians use is where one may be ``maximumWidth`` wide, so that no name in the table
    /// is cut on an iPad, on the Mac or in a figure (row L189): the longest, *Geneva Convention on the Wounded and Sick, 1929*,
    /// takes about 286 points at the standard text size. A volume's topic can be of any length, and keeps the 260.
    nonisolated static let maximumNameWidth: CGFloat = 300

    /// The share of a narrower frame's width that such a label takes where there is room for it, three fifths, before it is
    /// cut to the share of any other label (``maximumShareOfWidth``) (row L189). Over the whole series, each president's term
    /// and each decade, an iPhone 17's graph draws as many labels as it would with every name cut to that share, and cuts 34
    /// of the 104 names in place of 47.
    nonisolated static let maximumShareForAName: CGFloat = 0.6

    /// The widest a label by the name historians use is in a frame.
    /// - Parameters:
    ///   - size: The frame, in points.
    ///   - widest: The widest that any other label is there.
    /// - Returns: The width, in points.
    nonisolated static func maximumNameWidth(for size: CGSize, beside widest: CGFloat) -> CGFloat {
        max(widest, widest >= maximumWidth ? maximumNameWidth : (size.width * maximumShareForAName).rounded(.down))
    }

    /// A label's widest in a frame: ``maximumWidth``, or two fifths of the frame where that is less, as on a phone. A
    /// frame 650 points wide or more, an iPad's, the Mac's and the figure's (1,144), keeps the 260.
    /// - Parameter size: The frame, in points.
    /// - Returns: The width, in points.
    nonisolated static func maximumWidth(for size: CGSize) -> CGFloat {
        min(maximumWidth, (size.width * maximumShareOfWidth).rounded(.down))
    }

    /// A named document: its row, its name and its count.
    struct Named {
        /// The row.
        let row: Int
        /// Its rank among the scope's most cited, from 1.
        let rank: Int
        /// "Volume topic · tag · d45", whole, for VoiceOver, after the name historians use where it has one.
        let name: String
        /// Its volume's topic, uncut, or `""`.
        let topic: String
        /// Its volume's tag, or its volume's id.
        let tag: String
        /// The document's id.
        let documentID: String
        /// "Cited by 312 documents".
        let citedBy: String
        /// The name historians use, or `nil`.
        let known: SeriesDocumentName?
        /// Whether another of the scope's most cited goes by the same name, as the Yalta communiqué's two printings do: its
        /// label then gives its volume's tag after the name.
        let sharesItsName: Bool

        /// Its label's parts: the name and its year, or its volume's topic and tag.
        /// - Returns: The entry.
        func entry() -> SeriesGraphLabel.Entry {
            guard let known else {
                return SeriesGraphLabel.Entry(row: row, rank: rank, topic: topic, tag: tag, separator: " · ",
                                              detail: documentID + " · " + citedBy)
            }
            return SeriesGraphLabel.Entry(row: row, rank: rank, topic: known.name,
                                          tag: String(known.year) + (sharesItsName ? " · " + tag : ""), separator: ", ",
                                          detail: citedBy)
        }
    }

    /// A volume's label for the graph's names, apart: its topic uncut and its tag, as the window passes them
    /// (`VolumeLabels.distilledVolumeLabelParts`).
    /// - Parameter entry: The volume's manifest entry.
    /// - Returns: Its topic, with its runs of white space made single spaces, and its tag.
    nonisolated static func volumeLabelParts(for entry: VolumeManifestEntry) -> VolumeLabelParts {
        let parts = VolumeLabels.distilledVolumeLabelParts(volumeId: entry.volumeId, subseries: entry.subseries,
                                                           title: entry.displayTitle)
        return VolumeLabelParts(topic: collapsed(parts.topic), tag: parts.tag)
    }

    /// The documents the graph names, most cited first, with their names.
    /// - Parameters:
    ///   - model: The views' model.
    ///   - volumeLabel: A volume's topic and tag, when the manifest knows the volume.
    /// - Returns: The named documents.
    static func named(model: SeriesViewsModel, volumeLabel: (String) -> VolumeLabelParts?) -> [Named] {
        guard let index = BundledSemanticVectors.index else { return [] }
        let documents = model.mostCited.map { index.document(at: $0) }
        let known = documents.map { document in
            document.flatMap { SeriesDocumentNames.name(volumeID: $0.volumeID, documentID: $0.documentID) }
        }
        let titles = known.compactMap { $0?.title }
        return model.mostCited.enumerated().compactMap { offset, row -> Named? in
            guard let document = documents[offset], row < model.citedBy.count else { return nil }
            let parts = volumeLabel(document.volumeID)
            let topic = parts?.topic ?? ""
            let tag = parts?.tag ?? document.volumeID
            let place = SeriesMapsExport.documentName(volumeTitle: topic.isEmpty ? tag : topic + " · " + tag,
                                                      volumeID: document.volumeID, documentID: document.documentID)
            let title = known[offset]?.title
            return Named(
                row: row, rank: offset + 1, name: [title, place].compactMap { $0 }.joined(separator: ". "),
                topic: topic, tag: tag, documentID: document.documentID,
                citedBy: String(format: String(localized: "seriesMaps.graph.citedBy %@",
                                               defaultValue: "Cited by %@"),
                                CountCopy.documents(Int(model.citedBy[row]))),
                known: known[offset], sharesItsName: titles.filter { $0 == title }.count > 1)
        }
    }

    /// The labels for a frame: each named document projected through the camera, its label measured, and the labels
    /// placed by the kit's rule (`SeriesGraph.LabelLayout`): above a document where they fit, else beside it with a
    /// line to it, documents drawn on top of one another sharing one, a document out of frame not named, none on
    /// the key, which the screen and the figure draw in the frame's corner (`SeriesGraphKey.box`, row L100), and none
    /// on the marker around a small scope's documents, at the size the frame draws it (row L137, #2265).
    /// - Parameters:
    ///   - model: The views' model.
    ///   - size: The frame, in points.
    ///   - camera: The camera, or the model's when `nil`.
    ///   - maximumLabelWidth: A label's widest, or the frame's (``maximumWidth(for:)``) when `nil`. A test passes
    ///     ``maximumWidth`` to count what a phone's graph would name without the share (row L100).
    ///   - drawsKey: Whether the frame has the key in its corner, which a folded page has in its sheet (row L189).
    ///   - textSize: The text size the labels are drawn at, or the reader's when `nil`. A figure is drawn at the standard one,
    ///     and measured at a reader's largest its labels took the room of others (row L189).
    ///   - volumeLabel: A volume's topic and tag, when known.
    /// - Returns: The labels to draw.
    static func labels(model: SeriesViewsModel, size: CGSize, camera: SemanticMapCamera? = nil,
                       maximumLabelWidth: CGFloat? = nil, drawsKey: Bool = true, textSize: DynamicTypeSize? = nil,
                       volumeLabel: (String) -> VolumeLabelParts?) -> [SeriesGraphLabel] {
        guard size.width > 0, size.height > 0 else { return [] }
        let named = named(model: model, volumeLabel: volumeLabel).filter { $0.row < model.graphPositions.count }
        var entries: [Int: SeriesGraphLabel.Entry] = [:]
        let widest = maximumLabelWidth ?? maximumWidth(for: size)
        let candidates = named.map { document -> SeriesGraph.LabelLayout.Candidate in
            let grid = model.graphPositions[document.row]
            let anchor = SemanticMapLabelLayout.project(SIMD2<Float>(Float(grid.x), Float(grid.y)),
                                                        camera: camera ?? model.graphCamera, size: size)
            let entry = document.entry()
            entries[document.rank] = entry
            let cut = measure(entry, maximumWidth: widest, at: textSize)
            guard document.known != nil else {
                return SeriesGraph.LabelLayout.Candidate(rank: document.rank, anchor: anchor, size: cut)
            }
            let whole = measure(entry, maximumWidth: maximumNameWidth(for: size, beside: widest), at: textSize)
            return SeriesGraph.LabelLayout.Candidate(rank: document.rank, anchor: anchor, size: whole,
                                                     narrower: cut.width < whole.width ? cut : nil)
        }
        // #2265 (row L137): the marker around each of a small scope's documents, at this frame's scale. The screen
        // draws it 12 points across, where the layout moves nothing; a figure's plate draws it the share of its height
        // that the screen's is of the graph's, 28.6 points on a plate made at an iPhone 17's graph, and a label above
        // it at the screen's spacing lay inside it. A scope too large to mark draws none
        // (`SemanticMapMarkers.rows(scopeFlags:)`).
        let markerDiameter = model.markedDocumentCount > 0
            ? model.graphRenderer?.markerDiameter(inFrameOfHeight: size.height) ?? 0
            : 0
        return SeriesGraph.LabelLayout.place(candidates, in: size, avoiding: drawsKey ? [SeriesGraphKey.box(at: textSize)] : [],
                                             markerDiameter: markerDiameter).map { placement in
            SeriesGraphLabel(entries: placement.ranks.compactMap { entries[$0] }, frame: placement.frame,
                             anchors: placement.anchors, leaderEnd: placement.leaderEnd)
        }
    }

    /// The ranks the labels name, the most cited first, which a figure's statement names
    /// (`SeriesMapsExport.graphProvenance(…labelledRanks:…)`).
    /// - Parameter labels: The labels drawn.
    /// - Returns: Their ranks.
    static func ranks(_ labels: [SeriesGraphLabel]) -> [Int] {
        labels.flatMap { $0.entries.map(\.rank) }.sorted()
    }

    /// The room a label keeps beyond its lines' measured width, in points. SwiftUI draws a caption a little wider than
    /// the platform measures it, and a line given exactly its measured width was cut: the check copy read
    /// "d684 · Cited by 144 docume…" on the label whose count was its wider line.
    nonisolated static let widthSlack: CGFloat = 8

    /// A document's label's size: its name's line, no wider than `widest`, over its count's, in the label's two
    /// fonts, as the platform measures them, with ``widthSlack`` beside. A point either way does not move a label:
    /// placing keeps 4 points between labels. The count's line is never cut (`SeriesGraphLabelText`), so a label is
    /// at least as wide as it, whatever `widest` says (row L100).
    /// - Parameters:
    ///   - entry: The document.
    ///   - widest: The frame's widest label (``maximumWidth(for:)``).
    ///   - size: The text size, or the reader's when `nil`.
    /// - Returns: The label's size, in points.
    private static func measure(_ entry: SeriesGraphLabel.Entry, maximumWidth widest: CGFloat,
                                at size: DynamicTypeSize?) -> CGSize {
        let nameLine = textSize(entry.line, weight: .medium, at: size)
        let detailLine = textSize(entry.detail, weight: .regular, at: size)
        let widest = max(widest, detailLine.width + widthSlack)
        return CGSize(width: min(widest, max(nameLine.width, detailLine.width) + widthSlack),
                      height: nameLine.height + detailLine.height)
    }

    /// A region's name's size on *Meaning*'s map, which draws it in the font of a label's first line, with the room SwiftUI
    /// draws it wider (``widthSlack``) (row L189, #2380).
    /// - Parameters:
    ///   - name: The name.
    ///   - textSize: The text size it is drawn at.
    /// - Returns: The size, in points.
    static func nameSize(_ name: String, at textSize: DynamicTypeSize) -> CGSize {
        if let known = nameSizes[textSize]?[name] { return known }
        let line = Self.textSize(name, weight: .medium, at: textSize)
        let size = CGSize(width: line.width + widthSlack, height: line.height)
        nameSizes[textSize, default: [:]][name] = size
        return size
    }

    /// The names measured so far, by text size. *Meaning*'s map asks for up to 172 regions' at each step of a pan.
    private static var nameSizes: [DynamicTypeSize: [String: CGSize]] = [:]

    /// A line's size in the caption font the labels and the key draw in, at a text size, or at the reader's when `nil`. A
    /// Mac's text has one size.
    fileprivate static func textSize(_ text: String, weight: PlatformFont.Weight, at size: DynamicTypeSize?) -> CGSize {
        #if os(macOS)
        let base = PlatformFont.preferredFont(forTextStyle: .caption2)
        #else
        let base = PlatformFont.preferredFont(
            forTextStyle: .caption2,
            compatibleWith: size.map { UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory($0)) })
        #endif
        let font = PlatformFont.systemFont(ofSize: base.pointSize, weight: weight)
        let size = (text as NSString).size(withAttributes: [.font: font])
        return CGSize(width: size.width.rounded(.up), height: size.height.rounded(.up))
    }

    /// A title with its runs of white space, the manifest's line breaks among them, made single
    /// spaces.
    nonisolated private static func collapsed(_ title: String) -> String {
        title.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

#if os(macOS)
/// The platform's font, which measures a label's lines.
private typealias PlatformFont = NSFont
#else
/// The platform's font, which measures a label's lines.
private typealias PlatformFont = UIFont
#endif

/// Bridges the graph's `MTKView` into SwiftUI: the map's surface, attached to the graph's renderer.
///
/// The same set-up as `SemanticMapSurface`, and for the same reasons, which that type's notes give:
/// the renderer exists before any view (it is built in the model's `init`), the view draws only the
/// frames the renderer asks for, and on the Mac the scroll wheel and a double click zoom.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
struct SeriesGraphSurface {

    /// The model holding the renderer.
    let model: SeriesViewsModel

    /// Builds the view and attaches the renderer.
    @MainActor
    func makeGraph() -> MTKView {
        #if os(macOS)
        let view = SemanticMapMTKView(frame: .zero, device: model.graphRenderer?.device)
        view.onZoom = { [weak model] factor in model?.zoom(by: factor) }
        #else
        let view = MTKView(frame: .zero, device: model.graphRenderer?.device)
        #endif
        view.enableSetNeedsDisplay = false
        view.isPaused = true
        view.preferredFramesPerSecond = 60
        view.colorPixelFormat = SemanticMapRenderer.pixelFormat
        view.clearColor = SemanticMapRenderer.backgroundClearColor
        if view.device == nil { view.device = MTLCreateSystemDefaultDevice() }
        attach(to: view)
        return view
    }

    /// Attaches the renderer.
    @MainActor
    func attach(to view: MTKView) {
        guard let renderer = model.graphRenderer else { return }
        renderer.register(view)
        guard view.delegate !== renderer else { return }
        view.device = renderer.device
        view.delegate = renderer
    }
}

#if os(macOS)
extension SeriesGraphSurface: NSViewRepresentable {
    func makeNSView(context: Context) -> MTKView { makeGraph() }
    func updateNSView(_ nsView: MTKView, context: Context) { attach(to: nsView) }
}
#else
extension SeriesGraphSurface: UIViewRepresentable {
    func makeUIView(context: Context) -> MTKView { makeGraph() }
    func updateUIView(_ uiView: MTKView, context: Context) { attach(to: uiView) }
}
#endif

/// The graph's figure: the offscreen Metal plate with the most-cited documents named over it, both
/// at the one export rectangle `exportGraphFigure` chose, as `SemanticMapFigureContent` assembles
/// the map's.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-03 (row L93): the labels are the screen's layer (`SeriesGraphLabelLayer`), lines and rings with them
struct SeriesGraphFigureContent: View {
    /// The points and links, rendered offscreen at `size × plateScale` pixels.
    let plate: CGImage
    /// The figure's raster scale.
    let plateScale: CGFloat
    /// The export rectangle in points, the labels' space.
    let size: CGSize
    /// The labels at the export's geometry.
    let labels: [SeriesGraphLabel]

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(decorative: plate, scale: plateScale)
            SeriesGraphLabelLayer(labels: labels)
                .frame(width: size.width, height: size.height)
            SeriesGraphKey()
                .padding(SeriesGraphKey.margin)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }
}
