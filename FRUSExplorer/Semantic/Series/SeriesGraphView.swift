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
/// The labels name the most-cited documents in scope, as the map's selection card names a document,
/// by their volume's title and their id (decision 370).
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
struct SeriesGraphView: View {

    /// The views' model, which holds the graph's renderer.
    let model: SeriesViewsModel
    /// A volume's concise label, its topic and its tag (`VolumeLabels.distilledVolumeLabel`), when the manifest knows
    /// the volume: the full title is the export's, and on a label it truncated to "Foreign Relations o…".
    let volumeLabel: (String) -> String?
    /// The window's doors, which the selection card opens.
    let actions: SeriesCardActions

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
                SeriesGraphKey()
                    .padding(12)
                    .allowsHitTesting(false)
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
                // taps: as an overlay on the surface the map's Open highlighted and opened nothing.
                SeriesDocumentCard(model: model, actions: actions)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
            if let maps = model.maps {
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

    /// The most-cited documents' names, where the graph draws them.
    private var labelOverlay: some View {
        GeometryReader { proxy in
            ForEach(SeriesGraphLabels.labels(model: model, size: proxy.size, volumeLabel: volumeLabel)) { label in
                SeriesGraphLabelText(label: label)
                    .position(label.position)
            }
        }
        .allowsHitTesting(false)
    }

    /// What the view shows while the series maps load, or why it cannot draw them.
    @ViewBuilder
    private var unavailableOverlay: some View {
        if let message = model.unavailable {
            ContentUnavailableView(
                String(localized: "seriesMaps.unavailable", defaultValue: "Series maps unavailable"),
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
struct SeriesGraphKey: View {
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

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            entry(colour: Self.footnoteColour, text: Self.footnoteText)
            entry(colour: Self.textColour, text: Self.textText)
        }
        .padding(8)
        .background(Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
    }

    /// One line of the key.
    private func entry(colour: Color, text: String) -> some View {
        HStack(spacing: 6) {
            Rectangle().fill(colour).frame(width: 18, height: 2)
            Text(verbatim: text)
                .font(.caption2)
                .foregroundStyle(Color(white: 0.85))
        }
    }
}

/// A named document on the graph: where it is drawn, and its two lines.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
struct SeriesGraphLabel: Identifiable, Equatable {
    /// The document's row, which identifies it.
    let row: Int
    /// Where it is drawn, in points.
    let position: CGPoint
    /// Its volume's title, or its volume's id.
    let title: String
    /// Its id and how many documents cite it.
    let detail: String
    var id: Int { row }
}

/// A label's two lines, with the map's label treatment: white, over a double shadow.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
struct SeriesGraphLabelText: View {
    /// The label.
    let label: SeriesGraphLabel
    var body: some View {
        VStack(spacing: 0) {
            Text(verbatim: label.title)
                .font(.caption2.weight(.medium))
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: SeriesGraphLabels.maximumWidth)
            Text(verbatim: label.detail)
                .font(.caption2)
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.9), radius: 2)
        .shadow(color: .black.opacity(0.6), radius: 5)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Where the graph's labels go, and what they say.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
@MainActor
enum SeriesGraphLabels {

    /// A label's widest, in points.
    nonisolated static let maximumWidth: CGFloat = 260
    /// How near two labels may sit before the less cited one is left out.
    static let spacing = CGSize(width: 150, height: 30)

    /// A named document: its row, its name and its count.
    struct Named {
        /// The row.
        let row: Int
        /// "Volume title · d45".
        let name: String
        /// The title alone, or the volume's id.
        let title: String
        /// The document's id.
        let documentID: String
        /// "Cited by 312 documents".
        let citedBy: String
    }

    /// A volume's concise label, as the window passes it for the graph's names (`VolumeLabels.distilledVolumeLabel`).
    /// - Parameter entry: The volume's manifest entry.
    /// - Returns: Its topic and tag.
    nonisolated static func volumeLabel(for entry: VolumeManifestEntry) -> String {
        VolumeLabels.distilledVolumeLabel(volumeId: entry.volumeId, subseries: entry.subseries, title: entry.title)
    }

    /// The documents the graph names, most cited first, with their names.
    /// - Parameters:
    ///   - model: The views' model.
    ///   - volumeLabel: A volume's concise label, when known.
    /// - Returns: The named documents.
    static func named(model: SeriesViewsModel, volumeLabel: (String) -> String?) -> [Named] {
        guard let index = BundledSemanticVectors.index else { return [] }
        return model.mostCited.compactMap { row -> Named? in
            guard let document = index.document(at: row), row < model.citedBy.count else { return nil }
            let title = volumeLabel(document.volumeID).map(collapsed) ?? document.volumeID
            return Named(
                row: row,
                name: SeriesMapsExport.documentName(volumeTitle: title, volumeID: document.volumeID,
                                                    documentID: document.documentID),
                title: title, documentID: document.documentID,
                citedBy: String(format: String(localized: "seriesMaps.graph.citedBy %@",
                                               defaultValue: "Cited by %@"),
                                CountCopy.documents(Int(model.citedBy[row]))))
        }
    }

    /// The labels for a frame: each named document projected through the camera, a less cited one
    /// left out where it would sit on a more cited one, and one out of frame left out.
    /// - Parameters:
    ///   - model: The views' model.
    ///   - size: The frame, in points.
    ///   - camera: The camera, or the model's when `nil`.
    ///   - volumeLabel: A volume's concise label, when known.
    /// - Returns: The labels to draw.
    static func labels(model: SeriesViewsModel, size: CGSize, camera: SemanticMapCamera? = nil,
                       volumeLabel: (String) -> String?) -> [SeriesGraphLabel] {
        guard size.width > 0, size.height > 0 else { return [] }
        var placed: [SeriesGraphLabel] = []
        for named in named(model: model, volumeLabel: volumeLabel) where named.row < model.graphPositions.count {
            let grid = model.graphPositions[named.row]
            let anchor = SemanticMapLabelLayout.project(SIMD2<Float>(Float(grid.x), Float(grid.y)),
                                                        camera: camera ?? model.graphCamera, size: size)
            guard let point = place(anchor: anchor, in: size) else { continue }
            let crowded = placed.contains {
                abs($0.position.x - point.x) < spacing.width && abs($0.position.y - point.y) < spacing.height
            }
            guard !crowded else { continue }
            placed.append(SeriesGraphLabel(
                row: named.row, position: point, title: named.title,
                detail: named.documentID + " · " + named.citedBy))
        }
        return placed
    }

    /// Where a label goes for a document drawn at `anchor`: above it, so the point it names stays visible, and inside
    /// the frame, as the map nudges its names into an inset, since a label near an edge ran off it, its words cut by
    /// the view's bounds. A document out of frame is not named.
    /// - Parameters:
    ///   - anchor: Where the document is drawn, in points.
    ///   - size: The frame.
    /// - Returns: The label's centre, or `nil` for a document out of frame.
    nonisolated static func place(anchor: CGPoint, in size: CGSize) -> CGPoint? {
        guard anchor.x >= 0, anchor.x <= size.width, anchor.y >= 0, anchor.y <= size.height else { return nil }
        let half = maximumWidth / 2
        return CGPoint(x: min(max(anchor.x, min(half, size.width / 2)), max(size.width - half, size.width / 2)),
                       y: min(max(anchor.y - 18, 16), max(size.height - 16, 16)))
    }

    /// A title with its runs of white space, the manifest's line breaks among them, made single
    /// spaces.
    private static func collapsed(_ title: String) -> String {
        title.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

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
            ForEach(labels) { label in
                SeriesGraphLabelText(label: label)
                    .position(label.position)
            }
            SeriesGraphKey()
                .padding(12)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }
}
