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
// SemanticVectorsKit is a module of its own in a package; Xcode compiles its sources into the app
// target (project.yml), where its types are already in this module and the import is compiled out.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

/// What the map's colour means.
///
/// Every lens here is computable from data the app already carries — the map's own cluster ids, the
/// manifest's coverage dates, which volumes are indexed, and the bundled provenance aggregate — so
/// switching lens rewrites one byte per document (314 KB) and never touches a coordinate. The
/// design's remaining lenses (subject tags, administration) are the same shape: a per-volume lookup
/// filling the same palette index. Both are held back for a reason worth stating — 107 subseries and
/// 32 administrations against 16 slots means cycling hues, and a cycled categorical colour that no
/// key can name is decoration.
///
/// Version history:
///   1.0 — V-4: initial implementation
///   1.1 — 2026-11-24: FRUS Explorer Light's S28a — moved into FRUSCoreKit with the colouring, public,
///          without `simd`, whose `SIMD4` is the standard library's
///   1.2 — 2026-12-07: row Copy-3 (D1, the owner's answer 284) — `plateColoring`, the lens in a figure's facts line;
///         and, on the owner's answer 287, `plateColorSentence`, what the chronology's colors show
///   1.3 — 2026-12-08: row Copy-4 (the owner's answer 306) — `plateColorSentence` under the era and archival lenses
///         says that a document takes its volume's color, which is what those lenses color by
///   1.4 — 2026-12-19 (#2197): the availability lens's name, legend and plate lines where the host's volumes are
///         (`displayName(for:)`, `legend(for:)`, `plateColoring(for:)`, `plateColorSentence(for:)`): on a server, as
///         the web edition's are, the lens is "On This Server"
///   1.5 — 2026-12-23: row L176 (the owner's answer 831) — `caption(namesRegions:)`, whose sentence on the regions'
///         colors goes by where it stands: only Meaning's map has the names it can send a reader to
///   1.6 — 2026-12-31: row L217 (the owner's answer 1126) — ``kinds``, each of which the maps can show alone (``SemanticMapKind``)
public enum SemanticMapLens: String, CaseIterable, Identifiable, Sendable {
    /// The regions the layout found. The map's own structure, and the only lens whose data lives in
    /// the map artifact itself.
    case cluster
    /// When the documents were written — the axis a historian reaches for first.
    case era
    /// Whether this device can open the document. Turns the map into a picture of the reader's own
    /// library against the whole corpus.
    case availability
    /// Where the volume's documents were found — the archival category most of its source notes
    /// name. The design singles this one out: *"watch the central files give way to presidential
    /// libraries across the space"*.
    case provenance

    public var id: String { rawValue }

    /// Whether this lens can be drawn from what this build carries.
    ///
    /// **A lens that cannot be computed is withheld, not shown empty.** `provenance` reads the
    /// bundled aggregate's schema-2 `byVolume` table; an older artifact carries only `byDecade`, and
    /// colouring every volume "unknown" would say something false about the corpus rather than about
    /// the build. Same posture as `SourceProvenanceData.supportsVolumeScope`.
    ///
    /// - Parameter volumeProvenance: The per-volume provenance table, when the artifact has one.
    /// - Returns: `true` when the lens has data to draw.
    public func isAvailable(volumeProvenance: [VolumeProvenance]?) -> Bool {
        switch self {
        case .cluster, .era, .availability: return true
        case .provenance: return !(volumeProvenance ?? []).isEmpty
        }
    }

    /// The user-facing name.
    public var displayName: String {
        switch self {
        case .cluster:
            return String(localized: "semanticMap.lens.cluster", defaultValue: "Regions")
        case .era:
            return String(localized: "semanticMap.lens.era", defaultValue: "Era")
        case .availability:
            return String(localized: "semanticMap.lens.availability",
                          defaultValue: "Downloaded")
        case .provenance:
            return String(localized: "semanticMap.lens.provenance",
                          defaultValue: "Provenance")
        }
    }

    /// What the lens measures, in one sentence, for the caption under the map.
    ///
    /// `provenance` is the one that needs it, and the first draft of this caption was itself wrong.
    /// It is a **per-volume** reading — the category a volume's source notes name most often — on a
    /// map whose points are documents, so every point in a volume takes one colour. The draft called
    /// that colour the volume's "larger half", which is false for **76 of the 478** volumes the lens
    /// colours, where the winner holds under half the notes; it is a plurality. The caption now
    /// says so, and names the evidence floor, because a solid block of colour otherwise reads as a
    /// stronger claim than the data makes.
    ///
    /// Both figures are measured from the bundled `source-provenance-index.json`, and
    /// `SemanticMapSurfaceTests.provenanceCaptionFiguresAreMeasured` recomputes them through
    /// `SemanticMapVolumes.dominantProvenance`, so a regenerated index that moves either fails
    /// the suite. They moved at #1543: the Subject-Numeric File became a category, 37 volumes
    /// changed winner (30 to it), and the plurality-only count went from 75 to 86. The caption had
    /// said 73, a figure two regenerations old. They moved again at index version 81, from 86 of 499: 21 volumes of 1906 and
    /// earlier have no source notes (the owner's answer 795), and in others the marks over attachments no longer count.
    ///
    /// `cluster` gets one too, for a different reason: its key can name only one of the sixteen
    /// colours it uses (`namesEveryColour`), so the caption is what stops the other fifteen from
    /// looking like an unlabelled code. It said until row L176 that color separates neighboring regions and that the names
    /// are on the map. The 140 regions share 15 colors, by their number, so 28 of them have one of their own color among
    /// their five nearest; and the Timeline, Cross-References and a slice show no name.
    ///
    /// - Parameter namesRegions: Whether the regions' names stand beside the colors: on Meaning's map, and in a figure
    ///   of it that shows any.
    /// - Returns: The sentence, or `nil` for a lens that needs none.
    public func caption(namesRegions: Bool) -> String? {
        switch self {
        case .cluster:
            return namesRegions
                ? String(localized: "semanticMap.lens.cluster.caption",
                         defaultValue: "Each color marks several regions, so go by the names on the map.")
                : String(localized: "semanticMap.lens.cluster.caption.noNames",
                         defaultValue: "Each color marks several of the semantic map’s regions, so a color alone does not say which.")
        case .era, .availability:
            return nil
        case .provenance:
            return String(localized: "semanticMap.lens.provenance.caption.v4",
                          defaultValue: "Each volume takes the category its source notes name most often — a plurality, not a majority, for 76 of the 478 volumes it colors. Volumes with fewer than ten notes are left uncolored.")
        }
    }

    /// What the colour means, as a fragment for the facts line of an exported figure's plate (row Copy-3; D1, the
    /// owner's answer 284): the figure's lens stated once, in the line that already names the scope and the range,
    /// where the method block named it in a sentence of its own. The series maps take the semantic map's lens, so
    /// their plates use the same fragment.
    public var plateColoring: String {
        switch self {
        case .cluster:
            return String(localized: "semanticMap.lens.cluster.plate", defaultValue: "Colored by semantic-map region")
        case .era:
            return String(localized: "semanticMap.lens.era.plate", defaultValue: "Colored by era")
        case .availability:
            return String(localized: "semanticMap.lens.availability.plate",
                          defaultValue: "Colored by whether each volume is downloaded on this device")
        case .provenance:
            return String(localized: "semanticMap.lens.provenance.plate", defaultValue: "Colored by archival category")
        }
    }

    /// What a figure's colors show, in a sentence for the chronology's short plate (row Copy-3, the owner's answer
    /// 287, whose sentence the regions' lens has): where its columns' colors come from. The era, download and archival
    /// lenses color by volume, so their sentences say what each document's volume decides (row Copy-4).
    public var plateColorSentence: String {
        switch self {
        case .cluster:
            return String(localized: "semanticMap.lens.cluster.plateSentence",
                          defaultValue: "The colors come from similarity clusters measured by an AI model.")
        case .era:
            return String(localized: "semanticMap.lens.era.plateSentence",
                          defaultValue: "Each document takes the color of the era its volume covers: before 1900, 1900 to 1944, 1945 to 1990, or from 1991.")
        case .availability:
            return String(localized: "semanticMap.lens.availability.plateSentence",
                          defaultValue: "The colors show whether each document’s volume is downloaded on this device.")
        case .provenance:
            return String(localized: "semanticMap.lens.provenance.plateSentence",
                          defaultValue: "Each document takes the color of the archival category its volume’s source notes name most often.")
        }
    }

    /// Whether the key under the map can name every colour the lens produces.
    ///
    /// **`cluster` cannot, and says so rather than pretending.** It cycles 172 regions through 15
    /// slots — adjacency, not identity, is what its colour conveys, and the region *names* are drawn
    /// on the map itself. Every other lens names each colour exactly once, and
    /// `SemanticMapSurfaceTests` holds them to it against the slots the colouring actually hands out.
    public var namesEveryColour: Bool {
        switch self {
        case .cluster: return false
        case .era, .availability, .provenance: return true
        }
    }

    /// The legend, in palette-index order — so a caller can label the colours without knowing how
    /// the indices are assigned.
    public var legend: [String] {
        switch self {
        case .cluster:
            // One entry, and `namesEveryColour` is false: the other fifteen slots cycle through 172
            // regions, which the map labels by name where they sit.
            return [String(localized: "semanticMap.legend.unclustered",
                           defaultValue: "Between regions")]
        case .era:
            return CoverageEra.allCases.map(\.label)
        case .availability:
            return [String(localized: "semanticMap.legend.notDownloaded",
                           defaultValue: "Not downloaded"),
                    String(localized: "semanticMap.legend.downloaded",
                           defaultValue: "Downloaded")]
        case .provenance:
            // Slot 0 is every volume the lens will not speak for: the 30 the aggregate does not cover
            // at all, plus the 24 whose whole volume rests on fewer than ten notes. One slot rather
            // than two because both mean the same thing to a reader — there is not enough here to
            // colour — and a key that named two kinds of absence would invite them to read a
            // distinction that is an artifact of whether one note happened to parse.
            return [String(localized: "semanticMap.legend.noProvenance.v2",
                           defaultValue: "Too few source notes")]
                + SourceProvenanceCategory.allCases.map(\.displayName)
        }
    }

    /// ``legend``'s names as the map's narrow key draws them: the short name of the one type of source whose whole name is wider
    /// than a column (`SourceProvenanceCategory.shortName`, row L175). VoiceOver says ``legend``'s.
    var keyNames: [String] {
        self == .provenance ? legend.prefix(1) + SourceProvenanceCategory.allCases.map(\.shortName) : legend
    }

    // MARK: - Where the host's volumes are (#2197)

    /// The user-facing name where the host's volumes are: on a server, which holds every volume it serves, the
    /// availability lens is "On This Server"; on the reader's device, and for every other lens, ``displayName``.
    ///
    /// - Parameter place: Where the host's volumes are.
    /// - Returns: The name.
    public func displayName(for place: LibraryPlace) -> String {
        guard self == .availability, place == .server else { return displayName }
        return String(localized: "semanticMap.lens.availability.server",
                      defaultValue: "On This Server")
    }

    /// ``plateColoring`` where the host's volumes are: on a server, the availability lens colors by whether each
    /// volume is on it; on the reader's device, and for every other lens, ``plateColoring``.
    ///
    /// - Parameter place: Where the host's volumes are.
    /// - Returns: The fragment for a figure's facts line.
    public func plateColoring(for place: LibraryPlace) -> String {
        guard self == .availability, place == .server else { return plateColoring }
        return String(localized: "semanticMap.lens.availability.plate.server",
                      defaultValue: "Colored by whether each volume is on this server")
    }

    /// ``plateColorSentence`` where the host's volumes are: on a server, the availability lens's sentence says whether
    /// each document's volume is on it; on the reader's device, and for every other lens, ``plateColorSentence``.
    ///
    /// - Parameter place: Where the host's volumes are.
    /// - Returns: The sentence.
    public func plateColorSentence(for place: LibraryPlace) -> String {
        guard self == .availability, place == .server else { return plateColorSentence }
        return String(localized: "semanticMap.lens.availability.plateSentence.server",
                      defaultValue: "The colors show whether each document’s volume is on this server.")
    }

    /// ``legend`` where the host's volumes are: on a server, the availability lens's two entries say whether a
    /// volume is on it, in the same palette order; on the reader's device, and for every other lens, ``legend``.
    ///
    /// - Parameter place: Where the host's volumes are.
    /// - Returns: The legend, in palette-index order.
    public func legend(for place: LibraryPlace) -> [String] {
        guard self == .availability, place == .server else { return legend }
        return [String(localized: "semanticMap.legend.notDownloaded.server",
                       defaultValue: "Not on this server"),
                String(localized: "semanticMap.legend.downloaded.server",
                       defaultValue: "On this server")]
    }

    // MARK: - One kind alone (row L217)

    /// The kinds of volume the lens tells apart, in the order of its key, each of which the maps can show alone. None for the regions,
    /// which have their names on the map; and *Too few source notes* is no kind of source.
    public var kinds: [SemanticMapKind] {
        switch self {
        case .cluster: return []
        case .era: return CoverageEra.allCases.map(SemanticMapKind.era)
        case .availability: return [.downloaded(false), .downloaded(true)]
        case .provenance: return SourceProvenanceCategory.allCases.map(SemanticMapKind.source)
        }
    }

    /// What the menu of ``kinds`` chooses among, which VoiceOver says before the one chosen.
    public var kindsName: String {
        switch self {
        case .cluster: return ""
        case .era: return String(localized: "semanticMap.kinds.era", defaultValue: "Eras")
        case .availability: return String(localized: "semanticMap.kinds.availability", defaultValue: "Volumes")
        case .provenance: return String(localized: "semanticMap.kinds.provenance", defaultValue: "Sources")
        }
    }

    /// The menu's first item, which shows every kind.
    public var allKindsName: String {
        switch self {
        case .cluster: return ""
        case .era: return String(localized: "semanticMap.kinds.era.all", defaultValue: "All Eras")
        case .availability: return String(localized: "semanticMap.kinds.availability.all", defaultValue: "All Volumes")
        case .provenance: return String(localized: "semanticMap.kinds.provenance.all", defaultValue: "All Sources")
        }
    }
}

// MARK: - SemanticMapKind

/// One kind of volume that a lens gives a color of its own, which the maps can show alone (row L217, the owner's answer 1126): an era,
/// whether a volume is where the host keeps its volumes, or the archival category that most of a volume's source notes name.
///
/// Color is all that tells the archival categories apart on the maps. To a reader who can't tell red from green, presidential libraries
/// look like named file series, and in gray a third of the pairs of categories look alike. Shown alone, a kind needs no color to be
/// told: its documents are lit, and all the others are ground, as under a scope.
///
/// Version history:
///   1.0 — 2026-12-31: row L217
public enum SemanticMapKind: Hashable, Sendable {
    /// The volumes of one era.
    case era(CoverageEra)
    /// The volumes that are on the device, or on the host's server, or the ones that aren't.
    case downloaded(Bool)
    /// The volumes whose source notes name one archival category most often.
    case source(SourceProvenanceCategory)

    /// The lens that gives it a color.
    public var lens: SemanticMapLens {
        switch self {
        case .era: return .era
        case .downloaded: return .availability
        case .source: return .provenance
        }
    }

    /// Its place in the lens's key and its palette, by which its documents are colored
    /// (``SemanticMapColouring/indices(for:map:index:eraForVolume:isDownloaded:provenanceForVolume:)``).
    public var slot: UInt8 {
        switch self {
        case .era(let era): return UInt8(era.rawValue % SemanticMapColouring.paletteSize)
        case .downloaded(let isHere): return isHere ? 1 : 0
        case .source(let category): return UInt8(1 + (SourceProvenanceCategory.allCases.firstIndex(of: category) ?? 0))
        }
    }

    /// Its name, as the lens's key has it.
    ///
    /// - Parameter place: Where the host's volumes are.
    /// - Returns: The name.
    public func name(for place: LibraryPlace = .device) -> String { lens.legend(for: place)[Int(slot)] }

    /// Its name where there is little room for the whole one, as the map's narrow key draws it (``SemanticMapLens/keyNames``).
    public var shortName: String { lens.keyNames[Int(slot)] }

    /// Which documents are of the kind, as the words that follow their count: "in volumes whose source notes name presidential and
    /// other libraries most often", "in volumes of the era 1945 to 1990", "in volumes downloaded on this device".
    ///
    /// - Parameter place: Where the host's volumes are.
    /// - Returns: The phrase.
    public func phrase(for place: LibraryPlace = .device) -> String {
        String(format: String(localized: "semanticMap.kind.volumes %@", defaultValue: "in volumes %@"), whichVolumes(for: place))
    }

    /// Which volumes are of the kind, as the words that follow "volumes", or a scope's volumes where a figure names both ("in those of
    /// the 27 volumes of “1961-63” whose source notes name lot files most often", ``SemanticMapPlateScope/phrase(locale:)``).
    ///
    /// - Parameter place: Where the host's volumes are.
    /// - Returns: The words.
    func whichVolumes(for place: LibraryPlace) -> String {
        switch self {
        case .era(let era):
            switch era {
            case .pre1900: return String(localized: "semanticMap.kind.era.pre1900", defaultValue: "of the era before 1900")
            case .earlyTwentieth: return String(localized: "semanticMap.kind.era.earlyTwentieth", defaultValue: "of the era 1900 to 1944")
            case .coldWar: return String(localized: "semanticMap.kind.era.coldWar", defaultValue: "of the era 1945 to 1990")
            case .contemporary: return String(localized: "semanticMap.kind.era.contemporary", defaultValue: "of the era from 1991")
            }
        case .downloaded(let isHere):
            switch (isHere, place) {
            case (true, .device): return String(localized: "semanticMap.kind.downloaded", defaultValue: "downloaded on this device")
            case (false, .device): return String(localized: "semanticMap.kind.notDownloaded", defaultValue: "not downloaded on this device")
            case (true, .server): return String(localized: "semanticMap.kind.downloaded.server", defaultValue: "on this server")
            case (false, .server): return String(localized: "semanticMap.kind.notDownloaded.server", defaultValue: "not on this server")
            }
        case .source(let category):
            return String(format: String(localized: "semanticMap.kind.source %@",
                                         defaultValue: "whose source notes name %@ most often"), category.nameInSentence)
        }
    }

    /// What an export's scope line calls the kind: its name after the scope's, "1961–1963, Lot Files", or by itself in the whole series,
    /// where the line would say *Whole corpus* over a figure that colors one kind.
    ///
    /// - Parameters:
    ///   - scope: The scope's name, or `nil` for the whole series.
    ///   - place: Where the host's volumes are.
    /// - Returns: The label.
    public func label(within scope: String?, for place: LibraryPlace = .device) -> String {
        guard let scope, !scope.isEmpty else { return name(for: place) }
        return Self.joined(scope, name(for: place))
    }

    /// A scope and a kind of it, as one name or one phrase.
    static func joined(_ scope: String, _ kind: String) -> String {
        String(format: String(localized: "semanticMap.plate.scope.kind %@ %@", defaultValue: "%1$@, %2$@"), scope, kind)
    }

    // MARK: In a request

    /// The kind as a request carries it (``SemanticMapRequest/kindRawValue``), by a name that stays its own when a category or an era is
    /// added beside it, as its ``slot`` does not.
    public var rawValue: String {
        switch self {
        case .era(let era): return "era.\(era.rawValue)"
        case .downloaded(let isHere): return isHere ? "downloaded" : "notDownloaded"
        case .source(let category): return "source.\(category.rawValue)"
        }
    }

    /// The kind of that name, or `nil` for one that this build doesn't have.
    public init?(rawValue: String) {
        guard let kind = SemanticMapLens.allCases.flatMap(\.kinds).first(where: { $0.rawValue == rawValue }) else { return nil }
        self = kind
    }
}

/// Builds the per-document palette indices a lens implies.
///
/// The work is deliberately **per volume, not per document**: every lens except `cluster` is a
/// property of the volume, and the map's rows are contiguous per volume, so a lens is a few hundred
/// range fills rather than 314,616 lookups. `cluster` reads the map's own bytes.
///
/// Version history:
///   1.0 — V-4: initial implementation
///   1.1 — 2026-11-24: FRUS Explorer Light's S28a — moved into FRUSCoreKit with the lens, public;
///          ``scopeSummary(documents:volumes:ofVolumes:)``, the scope's sentence, out of
///          `SemanticMapSpikeView`
///   1.2 — 2026-11-30: row L77 of the plan of record from 2026-11-25 (#2120) — a scope of the reader's own documents:
///          ``scopeMask(documentKeys:map:index:eraForVolume:)``, ``ScopeMask/unplacedDocumentCount``,
///          ``ScopeMask/documentsByVolume`` and ``scopeSummary(reading:mask:indexedVolumeIDs:locale:)``
///   1.3 — 2026-12-04: row L97 (#2157) — a president's term: ``scopeMask(term:dates:map:index:eraForVolume:)``,
///          ``ScopeMask/spanDocumentCount`` and ``scopeSummary(term:mask:locale:)``
///   1.4 — 2026-12-13: row L126 — a scope counts its regions' documents by era (``ScopeMask/regionEraCounts``), so
///          every mask takes a volume's era
///   1.5 — 2026-12-22: row L168 (the owner's answers 717 to 723, 729 and 743) — a president's term takes the documents
///          of the days it shares with another by who was in office when each was written
///          (``scopeMask(term:dates:map:index:handovers:eraForVolume:)``), and its line names the day of the handover last
///   1.6 — 2026-12-25: row L179 (the owner's answer 757) — a range of dates the reader chooses:
///          ``scopeMask(range:dates:map:index:eraForVolume:)``, ``ScopeMask/leftOutDocumentCount`` and
///          ``scopeSummary(range:mask:locale:)``, over ``SemanticMapDateRange`` and ``SemanticMapDateChoice``
///   1.7 — 2026-12-31: row L217 (the owner's answer 1126) — one kind of volume alone, of a scope or of the whole series:
///          ``scopeMask(showing:colours:within:map:index:eraForVolume:)``, ``kindCounts(colours:within:)``,
///          ``kindCount(_:locale:)`` and ``kindSentence(_:mask:place:locale:)``
public enum SemanticMapColouring {

    /// How many palette slots the renderer holds.
    public static let paletteSize = 16

    /// Builds colour indices for every document.
    ///
    /// - Parameters:
    ///   - lens: The lens to colour by.
    ///   - map: The mapped placements.
    ///   - index: The vector index, for volume row ranges.
    ///   - eraForVolume: A volume's coverage era.
    ///   - isDownloaded: Whether a volume is indexed on this device.
    /// - Returns: One palette index per document, in row order.
    public static func indices(
        for lens: SemanticMapLens,
        map: SemanticMapVectors,
        index: SemanticVectorIndex,
        eraForVolume: (String) -> CoverageEra?,
        isDownloaded: (String) -> Bool,
        provenanceForVolume: (String) -> SourceProvenanceCategory? = { _ in nil }
    ) -> [UInt8] {
        var colours = [UInt8](repeating: 0, count: map.documentCount)
        switch lens {
        case .cluster:
            // Clusters are cycled through the palette rather than given unique colours: there are 172
            // of them and 16 slots, and a map that tried to distinguish all of them by hue would
            // distinguish none of them. Adjacency, not identity, is what the colour conveys — the
            // label at a region's centre is what names it.
            map.withPlacements { base, count in
                for row in 0..<count {
                    let cluster = base.loadUnaligned(
                        fromByteOffset: row * SemanticMapArtifacts.bytesPerDocument + 4,
                        as: UInt16.self).littleEndian
                    colours[row] = cluster == SemanticMapArtifacts.unclustered
                        ? 0
                        : UInt8(1 + Int(cluster) % (paletteSize - 1))
                }
            }
        case .era:
            for volume in index.volumes {
                guard let range = index.rows(forVolume: volume.volumeID) else { continue }
                let slot = UInt8((eraForVolume(volume.volumeID)?.rawValue ?? 0) % paletteSize)
                for row in range where row < colours.count { colours[row] = slot }
            }
        case .availability:
            for volume in index.volumes {
                guard let range = index.rows(forVolume: volume.volumeID) else { continue }
                let slot: UInt8 = isDownloaded(volume.volumeID) ? 1 : 0
                for row in range where row < colours.count { colours[row] = slot }
            }
        case .provenance:
            // Slot 0 is "no source notes", so a volume the aggregate does not cover is visibly a gap
            // rather than silently the first category — which is `centralDecimalFile`, the largest,
            // and would have absorbed every missing volume without a trace.
            for volume in index.volumes {
                guard let range = index.rows(forVolume: volume.volumeID) else { continue }
                let slot: UInt8
                if let category = provenanceForVolume(volume.volumeID),
                   let position = SourceProvenanceCategory.allCases.firstIndex(of: category) {
                    slot = UInt8(1 + position)
                } else {
                    slot = 0
                }
                for row in range where row < colours.count { colours[row] = slot }
            }
        }
        return colours
    }

    /// What a scope does to the map.
    ///
    /// Everything the reader can do to a scoped map needs the same three answers — which rows to
    /// draw brightly, how much is in scope, and which regions still have anything in them — and they
    /// all come from one pass over the volume ranges. Computing them separately is how the count
    /// under the map and the points on it start disagreeing.
    public struct ScopeMask: Equatable, Sendable {
        /// One byte per document: `0` in scope, `1` out. **The same array the GPU gets and picking
        /// reads**, which is the point — a mask stored twice is a mask that can differ from itself.
        public let flags: [UInt8]
        /// Documents in scope.
        public let documentCount: Int
        /// Volumes in scope that the artifact actually covers.
        public let volumeCount: Int
        /// Documents in scope per cluster id, for the clusters that have any.
        ///
        /// **Counts rather than a membership set, and the difference is visible on screen.** The
        /// artifact's clusters are whole-corpus, and the label layer ranks by size and keeps the top
        /// dozen — so ranking a scoped map by whole-corpus size gives the labels to the biggest
        /// regions in the *series*, which under a narrow scope may hold three documents each, while
        /// the region the scope actually fills goes unnamed. A region with nothing in scope is absent
        /// entirely rather than present with zero.
        public let regionCounts: [UInt16: Int]
        /// The same documents by their volumes' eras (row L126), keyed as the artifact keys a region's own
        /// (`SemanticMapArtifacts.Cluster.eraCounts`). A region's entry sums to its ``regionCounts``.
        ///
        /// **A region re-counted for a scope needs both.** Until L126 it took its count from the scope and kept the
        /// whole series' eras beside it, which the regions table printed and VoiceOver's list read: scoped to 1946, a
        /// region whose 1,848 documents are all of 1945–1990 was "1,848 documents, mostly 1900–1944".
        public let regionEraCounts: [UInt16: [String: Int]]
        /// The scope's documents that have no point on the map (L77, #2120): for a scope of documents, each distinct
        /// key with no row — a chapter's division, front matter or an appendix, which carry no vector, a document of a
        /// volume the artifact does not place, or a key that names no document. **Counted so the scope's sentence can
        /// say it, never dropped in silence.** Always 0 for a scope of volumes, which names no document.
        public let unplacedDocumentCount: Int
        /// For a scope of documents, how many of its documents on the map fall in each volume (L77): what the line
        /// reads to say how many are in volumes the device has not indexed, which a count over the device's index, as
        /// the word cloud's, leaves out (decision 355). Kept with the mask, which is made once for a scope, so that the
        /// line, drawn again at every move of the camera, sums a few volumes rather than walking the rows. Empty for a
        /// scope of volumes, whose volumes are in scope whole; filled for a president's term (L97) and a range of dates
        /// (L179), whose are not.
        public let documentsByVolume: [String: Int]
        /// For a president's term (row L97, #2157), how many of its documents are dated to a span rather than a day:
        /// each is in scope because its span meets the term, and may begin before the term or end after it, which the
        /// line says. For a range of dates (row L179), how many of its documents are: each span lies inside the range. 0 for
        /// every other scope; a default, so that every mask built before L97 is built as it was.
        public var spanDocumentCount = 0
        /// For a range of dates (row L179), how many documents are dated to a span that meets the range and runs past it.
        /// They are out of scope, and the line says how many. 0 for every other scope.
        public var leftOutDocumentCount = 0

        /// Creates a mask. A region's count is the sum of its eras' counts, so that the two cannot disagree (row L126).
        ///
        /// - Parameters:
        ///   - flags: One byte per document, `0` in scope.
        ///   - documentCount: Documents in scope.
        ///   - volumeCount: Volumes in scope.
        ///   - regionEraCounts: The documents in scope in each region, by their volumes' eras.
        ///   - unplacedDocumentCount: The scope's documents with no point on the map.
        ///   - documentsByVolume: For a scope of documents, how many fall in each volume.
        ///   - spanDocumentCount: For a term, how many of its documents are dated to a span.
        init(flags: [UInt8], documentCount: Int, volumeCount: Int, regionEraCounts: [UInt16: [String: Int]],
             unplacedDocumentCount: Int, documentsByVolume: [String: Int], spanDocumentCount: Int = 0) {
            self.flags = flags
            self.documentCount = documentCount
            self.volumeCount = volumeCount
            self.regionEraCounts = regionEraCounts
            regionCounts = regionEraCounts.mapValues { $0.values.reduce(0, +) }
            self.unplacedDocumentCount = unplacedDocumentCount
            self.documentsByVolume = documentsByVolume
            self.spanDocumentCount = spanDocumentCount
        }
    }

    /// Builds the scope mask for a set of volumes.
    ///
    /// - Parameters:
    ///   - volumeIDs: The volumes in scope, or `nil` for the whole series.
    ///   - map: The mapped placements, for cluster membership.
    ///   - index: The vector index, for volume row ranges.
    ///   - eraForVolume: A volume's coverage era, by which each region's documents in scope are counted (row L126).
    /// - Returns: The mask, or `nil` for an unscoped map — `nil` rather than an all-zero mask so
    ///   every caller can tell "no scope" from "a scope that happens to include everything", and so
    ///   the unscoped path allocates nothing.
    public static func scopeMask(
        volumeIDs: Set<String>?,
        map: SemanticMapVectors,
        index: SemanticVectorIndex,
        eraForVolume: (String) -> CoverageEra?
    ) -> ScopeMask? {
        guard let volumeIDs else { return nil }
        // Out by default: a row whose volume is not named is not in scope, and a volume the artifact
        // does not cover contributes nothing rather than silently widening the scope.
        var flags = [UInt8](repeating: 1, count: map.documentCount)
        var documents = 0
        var volumes = 0
        for volume in index.volumes where volumeIDs.contains(volume.volumeID) {
            guard let range = index.rows(forVolume: volume.volumeID) else { continue }
            volumes += 1
            for row in range where row < flags.count {
                flags[row] = 0
                documents += 1
            }
        }
        return ScopeMask(flags: flags, documentCount: documents, volumeCount: volumes,
                         regionEraCounts: regionEraCounts(inScope: flags, map: map, index: index,
                                                          eraForVolume: eraForVolume),
                         unplacedDocumentCount: 0, documentsByVolume: [:])
    }

    /// Builds the scope mask for a set of documents (L77, #2120): one of the reader's own sets — a tag, a collection,
    /// a working corpus or a saved search — by its documents' `"volumeId/documentId"` keys.
    ///
    /// **The flags are filled another way, and nothing that counts them changes.** Each key goes to its row as a
    /// reveal's does (`SemanticVectorIndex.row(documentID:volumeID:)`), split at its first `/`, and the documents, the
    /// volumes and the regions in scope are counted from the flags as a scope of volumes is: a volume is in scope when
    /// one of its documents is.
    ///
    /// **A key with no row is counted, never dropped in silence** (``ScopeMask/unplacedDocumentCount``): a chapter's
    /// division, front matter and an appendix carry no vector, a volume newer than the artifact has no rows, and a key
    /// with no `/` names no document. A key given twice counts once.
    ///
    /// **No documents is a scope, never the whole series**: an empty list, or one none of whose keys has a row, masks
    /// every row out, so a set that has gone or holds nothing draws the map as ground, and its sentence says why. So the
    /// mask is never `nil`, which is the volumes' answer for an unscoped map.
    ///
    /// - Parameters:
    ///   - documentKeys: The documents in scope, as `"volumeId/documentId"` keys.
    ///   - map: The mapped placements, for cluster membership.
    ///   - index: The vector index that keys the rows.
    ///   - eraForVolume: A volume's coverage era, by which each region's documents in scope are counted (row L126).
    /// - Returns: The mask.
    public static func scopeMask(
        documentKeys: [String],
        map: SemanticMapVectors,
        index: SemanticVectorIndex,
        eraForVolume: (String) -> CoverageEra?
    ) -> ScopeMask {
        var flags = [UInt8](repeating: 1, count: map.documentCount)
        var documents = 0
        var byVolume: [String: Int] = [:]
        var unplaced = 0
        var seen = Set<String>()
        for key in documentKeys where seen.insert(key).inserted {
            guard let slash = key.firstIndex(of: "/") else {
                unplaced += 1
                continue
            }
            let volumeID = String(key[..<slash])
            let documentID = String(key[key.index(after: slash)...])
            guard let row = index.row(documentID: documentID, volumeID: volumeID), row >= 0, row < flags.count
            else {
                unplaced += 1
                continue
            }
            // Two spellings of one document reach one row: the row is in scope once, and neither key is unplaced.
            if flags[row] == 1 {
                flags[row] = 0
                documents += 1
                byVolume[volumeID, default: 0] += 1
            }
        }
        return ScopeMask(flags: flags, documentCount: documents, volumeCount: byVolume.count,
                         regionEraCounts: regionEraCounts(inScope: flags, map: map, index: index,
                                                          eraForVolume: eraForVolume),
                         unplacedDocumentCount: unplaced, documentsByVolume: byVolume)
    }

    /// Builds the scope mask for a president's term (row L97, #2157): the documents the series' dates put in the term,
    /// whatever else their volumes hold.
    ///
    /// **Not the administration's volumes, which the Scope menu lit whole until L97.** A volume's documents run across
    /// terms, and the map, the timeline and the cross-reference graph read one mask: Theodore Roosevelt's 22 volumes on
    /// the map hold 18,347 documents and his term 7,567, so all three drew 10,780 documents of other terms as his. A
    /// document is in the term by ``SemanticMapTerm/holds(_:listed:)``, the administrations' profiles' rule, so the count
    /// is the profile's own; a volume is in scope when one of its documents is, as for a set of documents.
    ///
    /// **A document dated on a day two presidents share is in the term of the one in office when it was written** (row
    /// L168), by the list the administrations' profiles count with. The map holds only the documents it was made from, and
    /// the list has every one of those dated on such a day, so the map needs no rule for a document the list lacks.
    ///
    /// - Parameters:
    ///   - term: The term.
    ///   - dates: Each row's days, in the map's row order: `series-dates.bin`, which the series maps hold to the map's
    ///     rows when they load.
    ///   - map: The mapped placements, for cluster membership.
    ///   - index: The vector index, for the volumes' rows.
    ///   - handovers: The days the presidency changed and the documents dated on them, or `nil` where a host can't read
    ///     them, and then each such day is the incoming president's.
    ///   - eraForVolume: A volume's coverage era, by which each region's documents in scope are counted (row L126).
    /// - Returns: The mask, never `nil`: a term with no document on the map is a scope of none, never the whole series.
    public static func scopeMask(
        term: SemanticMapTerm,
        dates: SeriesDates,
        map: SemanticMapVectors,
        index: SemanticVectorIndex,
        handovers: PresidentialHandovers?,
        eraForVolume: (String) -> CoverageEra?
    ) -> ScopeMask {
        // The listed documents by their rows, which the vector index gives.
        var listed: [Int: PresidentialHandovers.Listing] = [:]
        for listing in handovers?.documents ?? [] {
            guard let row = index.row(documentID: listing.documentId, volumeID: listing.volumeId) else { continue }
            listed[row] = listing
        }
        return scopeMask(byDates: dates, map: map, index: index, eraForVolume: eraForVolume) { row, days in
            term.holds(days, listed: listed[row])
        }
    }

    /// Builds the scope mask for a range of dates the reader chose (row L179, the owner's answer 757): the documents dated
    /// inside it, in whatever volume they are.
    ///
    /// **Inside it, where a term takes every span that meets it** (``SemanticMapDateRange/holds(_:)``). A range can be a
    /// day or a week, and most documents dated to a span are editorial notes dated to their whole volume's years: October
    /// 16 to 28, 1962 meets the dates of 998 documents, and 694 of them run past it. Those are counted
    /// (``ScopeMask/leftOutDocumentCount``), so that the line can say so, and never dropped in silence.
    ///
    /// - Parameters:
    ///   - range: The range.
    ///   - dates: Each row's days, in the map's row order: `series-dates.bin`, which the series maps hold to the map's
    ///     rows when they load.
    ///   - map: The mapped placements, for cluster membership.
    ///   - index: The vector index, for the volumes' rows.
    ///   - eraForVolume: A volume's coverage era, by which each region's documents in scope are counted (row L126).
    /// - Returns: The mask, never `nil`: a range with nothing dated in it is a scope of none, never the whole series.
    public static func scopeMask(
        range: SemanticMapDateRange,
        dates: SeriesDates,
        map: SemanticMapVectors,
        index: SemanticVectorIndex,
        eraForVolume: (String) -> CoverageEra?
    ) -> ScopeMask {
        var leftOut = 0
        var mask = scopeMask(byDates: dates, map: map, index: index, eraForVolume: eraForVolume) { _, days in
            if range.leavesOut(days) { leftOut += 1 }
            return range.holds(days)
        }
        mask.leftOutDocumentCount = leftOut
        return mask
    }

    /// Builds the mask of one kind of volume shown alone (row L217, the owner's answer 1126): the documents of that color, of a scope's or
    /// of the whole series'.
    ///
    /// **A scope narrowed, and no second mask.** The maps' points, names and markers, a lasso, what a reader saves and every export go by
    /// one mask, so a kind narrows it there, and none of them can say something the others don't.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - colours: Each row's palette slot under the kind's lens (``indices(for:map:index:eraForVolume:isDownloaded:provenanceForVolume:)``).
    ///   - scope: The reader's scope, or `nil` for the whole series.
    ///   - map: The mapped placements, for cluster membership.
    ///   - index: The vector index, for the volumes' rows.
    ///   - eraForVolume: A volume's coverage era, by which each region's documents in scope are counted (row L126).
    /// - Returns: The mask, never `nil`: a kind that the scope has nothing of is a scope of none.
    public static func scopeMask(
        showing kind: SemanticMapKind,
        colours: [UInt8],
        within scope: ScopeMask?,
        map: SemanticMapVectors,
        index: SemanticVectorIndex,
        eraForVolume: (String) -> CoverageEra?
    ) -> ScopeMask {
        var flags = [UInt8](repeating: 1, count: map.documentCount)
        var byVolume: [String: Int] = [:]
        let slot = kind.slot, colored = min(flags.count, colours.count)
        for volume in index.volumes {
            guard let rows = index.rows(forVolume: volume.volumeID) else { continue }
            var shown = 0
            for row in rows where row < colored && colours[row] == slot && (scope?.flags[row] ?? 0) == 0 {
                flags[row] = 0
                shown += 1
            }
            if shown > 0 { byVolume[volume.volumeID, default: 0] += shown }
        }
        return ScopeMask(flags: flags, documentCount: byVolume.values.reduce(0, +), volumeCount: byVolume.count,
                         regionEraCounts: regionEraCounts(inScope: flags, map: map, index: index,
                                                          eraForVolume: eraForVolume),
                         unplacedDocumentCount: 0, documentsByVolume: byVolume)
    }

    /// How many documents each color has, of a scope's or of the whole series', by palette slot: which kinds the maps' menu has to offer.
    ///
    /// - Parameters:
    ///   - colours: Each row's palette slot.
    ///   - scope: The reader's scope, or `nil` for the whole series.
    /// - Returns: ``paletteSize`` counts.
    public static func kindCounts(colours: [UInt8], within scope: ScopeMask?) -> [Int] {
        var counts = [Int](repeating: 0, count: paletteSize)
        for (row, slot) in colours.enumerated() where Int(slot) < paletteSize && (scope?.flags[row] ?? 0) == 0 {
            counts[Int(slot)] += 1
        }
        return counts
    }

    /// How many documents a kind shown alone has, and in how many volumes: "35,737 documents in 109 volumes", for the maps' key.
    ///
    /// - Parameters:
    ///   - mask: The kind's mask (``scopeMask(showing:colours:within:map:index:eraForVolume:)``).
    ///   - locale: The locale that groups the counts.
    /// - Returns: The words.
    public static func kindCount(_ mask: ScopeMask, locale: Locale = .autoupdatingCurrent) -> String {
        guard mask.documentCount > 0 else {
            return scopeSummary(documents: 0, volumes: 0, ofVolumes: 0, locale: locale)
        }
        return String(format: String(localized: "semanticMap.kind.count %@ %@", defaultValue: "%1$@ in %2$@"),
                      CountCopy.documents(mask.documentCount, locale: locale), CountCopy.volumes(mask.volumeCount, locale: locale))
    }

    /// What an export's method says of a kind shown alone, after what it says of the scope: "Shown alone: the 35,737 documents in volumes
    /// whose source notes name presidential and other libraries most often."
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - mask: Its mask.
    ///   - place: Where the host's volumes are.
    ///   - locale: The locale that groups the count.
    /// - Returns: The sentence.
    public static func kindSentence(_ kind: SemanticMapKind, mask: ScopeMask, place: LibraryPlace = .device,
                                    locale: Locale = .autoupdatingCurrent) -> String {
        guard mask.documentCount > 0 else {
            return String(format: String(localized: "semanticMap.kind.alone.none %@",
                                         defaultValue: "Shown alone: the documents %@, of which there are none."), kind.phrase(for: place))
        }
        return String(format: String(localized: "semanticMap.kind.alone %@ %@", defaultValue: "Shown alone: the %1$@ %2$@."),
                      CountCopy.documents(mask.documentCount, locale: locale), kind.phrase(for: place))
    }

    /// The mask of the documents a rule takes by their dates, which a term's scope and a range's share: one pass over the
    /// rows' days, and the volumes and the regions counted from the flags.
    ///
    /// - Parameters:
    ///   - dates: Each row's days, in the map's row order.
    ///   - map: The mapped placements, for cluster membership.
    ///   - index: The vector index, for the volumes' rows.
    ///   - eraForVolume: A volume's coverage era.
    ///   - holds: Whether the scope holds a row, by its days. Asked once for each row of the map.
    /// - Returns: The mask.
    private static func scopeMask(
        byDates dates: SeriesDates,
        map: SemanticMapVectors,
        index: SemanticVectorIndex,
        eraForVolume: (String) -> CoverageEra?,
        holds: (Int, SeriesMapArtifacts.DayRange) -> Bool
    ) -> ScopeMask {
        var flags = [UInt8](repeating: 1, count: map.documentCount)
        var documents = 0
        var spans = 0
        dates.forEachRange { row, days in
            guard row < flags.count, holds(row, days) else { return }
            flags[row] = 0
            documents += 1
            if !days.isSingleDay { spans += 1 }
        }
        var byVolume: [String: Int] = [:]
        for volume in index.volumes {
            guard let rows = index.rows(forVolume: volume.volumeID) else { continue }
            let inScope = rows.reduce(0) { $0 + ($1 < flags.count && flags[$1] == 0 ? 1 : 0) }
            if inScope > 0 { byVolume[volume.volumeID, default: 0] += inScope }
        }
        return ScopeMask(flags: flags, documentCount: documents, volumeCount: byVolume.count,
                         regionEraCounts: regionEraCounts(inScope: flags, map: map, index: index,
                                                          eraForVolume: eraForVolume),
                         unplacedDocumentCount: 0, documentsByVolume: byVolume, spanDocumentCount: spans)
    }

    /// The documents in scope in each region, by their volumes' eras, from the flags: one pass over the volumes' rows,
    /// which every mask shares (row L126; until then the regions' counts alone).
    ///
    /// A volume has one era, as the artifact's own counts take it (`SemanticMapPacker`), so it is asked for once, and
    /// only for a volume with a document in scope in a region.
    ///
    /// - Parameters:
    ///   - flags: One byte per document, `0` in scope.
    ///   - map: The mapped placements, for cluster membership.
    ///   - index: The vector index, for the volumes' rows.
    ///   - eraForVolume: A volume's coverage era, or `nil` for a volume with no usable coverage range.
    /// - Returns: Each region with anything in scope, and how much of it falls in each era.
    private static func regionEraCounts(
        inScope flags: [UInt8],
        map: SemanticMapVectors,
        index: SemanticVectorIndex,
        eraForVolume: (String) -> CoverageEra?
    ) -> [UInt16: [String: Int]] {
        var counts: [UInt16: [String: Int]] = [:]
        map.withPlacements { base, count in
            let placed = min(count, flags.count)
            for volume in index.volumes {
                guard let rows = index.rows(forVolume: volume.volumeID) else { continue }
                var byRegion: [UInt16: Int] = [:]
                for row in rows where row < placed && flags[row] == 0 {
                    let cluster = base.loadUnaligned(
                        fromByteOffset: row * SemanticMapArtifacts.bytesPerDocument + 4,
                        as: UInt16.self).littleEndian
                    if cluster != SemanticMapArtifacts.unclustered { byRegion[cluster, default: 0] += 1 }
                }
                guard !byRegion.isEmpty else { continue }
                let era = eraKey(eraForVolume(volume.volumeID))
                for (region, documents) in byRegion { counts[region, default: [:]][era, default: 0] += documents }
            }
        }
        return counts
    }

    /// An era's key in a region's counts, as the artifact writes it: the era's raw value, or "unknown" for a volume
    /// with no usable coverage range (`SemanticVectorsRunner`).
    ///
    /// - Parameter era: The era, or `nil`.
    /// - Returns: The key.
    static func eraKey(_ era: CoverageEra?) -> String { era.map { String($0.rawValue) } ?? "unknown" }

    /// How much of the corpus a scope holds, and at what grain.
    ///
    /// **It says "every document in", and that phrase is the honest part.** Every scope this control
    /// offers is a set of VOLUMES — a subseries, a detected topic's volumes, and an administration's
    /// volumes where the series' dates cannot be read, which its term otherwise takes (row L97,
    /// ``scopeSummary(term:mask:locale:)``) — so scoping to *Nuclear Nonproliferation* lights all 7,702 documents in the 26
    /// volumes carrying that tag, not the documents about nonproliferation. On a chart that
    /// distinction hides inside a bar; on a map the reader watches those documents land in regions
    /// named `salmon constantinople`, and without this sentence the obvious reading is that the
    /// model placed them badly.
    ///
    /// - Parameters:
    ///   - documents: Documents in scope.
    ///   - volumes: Volumes in scope.
    ///   - ofVolumes: Volumes the artifact places.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The sentence.
    public static func scopeSummary(documents: Int, volumes: Int, ofVolumes: Int,
                                    locale: Locale = .autoupdatingCurrent) -> String {
        guard documents > 0 else {
            return String(localized: "semanticMap.scope.empty",
                          defaultValue: "No mapped documents in this scope.")
        }
        // "All … documents on the map from 27 volumes" rather than "every document in" them: a chapter's opening page,
        // front matter and an appendix have no point on the map (7,133 of the app's 321,749 rows at index version 81).
        // It said "mapped documents — whole volumes" until row L176 (the owner's answer 831), which explained neither.
        return CountCopy.phrase(
            documents,
            one: String(localized: "semanticMap.scope.summary.one",
                        defaultValue: "In scope: the %1$@ document on the map from %2$@ of the series’ %3$@ volumes."),
            many: String(localized: "semanticMap.scope.summary.many",
                         defaultValue: "In scope: all %1$@ documents on the map from %2$@ of the series’ %3$@ volumes."),
            then: [volumes.formatted(.number.locale(locale)), ofVolumes.formatted(.number.locale(locale))], locale: locale)
    }

    /// How much of the map a president's scope holds (row L97, #2157): the line under the controls, and what the exports
    /// say of the scope.
    ///
    /// **It must not say "whole volumes"**, which the volumes' sentence must: it names the documents dated in the term,
    /// the days that bound it and the volumes the documents fall in. The days are its first and its last, which is the
    /// day its successor took office: John F. Kennedy's run to 22 November 1963, and the term holds the documents written
    /// that day before he died (row L168; until then the line named the day before). A document dated to a span is in
    /// scope where the span meets the term, so it may begin before the term or end after it, and the line says how many
    /// are.
    ///
    /// - Parameters:
    ///   - term: The term.
    ///   - mask: The mask its documents made (``scopeMask(term:dates:map:index:handovers:eraForVolume:)``).
    ///   - locale: The locale that groups the counts and names the days; the reader's own unless a test passes one.
    /// - Returns: The sentence, or the sentences, one after another.
    public static func scopeSummary(term: SemanticMapTerm, mask: ScopeMask,
                                    locale: Locale = .autoupdatingCurrent) -> String {
        guard mask.documentCount > 0 else {
            return String(localized: "semanticMap.scope.empty",
                          defaultValue: "No mapped documents in this scope.")
        }
        let documents = CountCopy.documents(mask.documentCount, locale: locale)
        let volumes = CountCopy.volumes(mask.volumeCount, locale: locale)
        let first = SeriesMapsExport.dayName(term.firstDay, locale: locale)
        var sentence: String
        if let endDay = term.endDay {
            // The first day keeps a comma after its year where the locale writes one before it: "January 20, 1961, to
            // November 22, 1963" (the owner's ruling in row 1.1's copy pass, answer 399).
            sentence = String(format: String(
                localized: "semanticMap.scope.term %@ %@ %@ %@",
                defaultValue: "In scope: the %1$@ on the map dated in the term, %2$@ to %3$@, in %4$@."),
                documents, SeriesMapsExport.openingDayName(term.firstDay, locale: locale),
                SeriesMapsExport.dayName(endDay, locale: locale), volumes)
        } else {
            sentence = String(format: String(
                localized: "semanticMap.scope.term.sitting %@ %@ %@",
                defaultValue: "In scope: the %1$@ on the map dated in the term, from %2$@, in %3$@."),
                documents, first, volumes)
        }
        if mask.spanDocumentCount == 1 {
            sentence += " " + String(
                localized: "semanticMap.scope.term.spans.one",
                defaultValue: "One of them is dated to a span rather than a day, and is in scope because the span overlaps the term.")
        } else if mask.spanDocumentCount > 1 {
            sentence += " " + String(format: String(
                localized: "semanticMap.scope.term.spans.many %@",
                defaultValue: "Of them, %@ are dated to a span rather than a day, and are in scope because the span overlaps the term."),
                mask.spanDocumentCount.formatted(.number.locale(locale)))
        }
        return sentence
    }

    /// How much of the map a range of dates holds (row L179, the owner's answer 757): the line under the controls, and what
    /// the exports say of the scope, so it takes no contraction.
    ///
    /// It names the days as the reader chose them, counts the documents dated inside them and the volumes those fall in, and
    /// then says how many documents are dated to spans that run past the days, which the range leaves out: without that
    /// sentence, "304 documents" would read as everything the series has on those days.
    ///
    /// - Parameters:
    ///   - range: The range.
    ///   - mask: The mask its documents made (``scopeMask(range:dates:map:index:eraForVolume:)``).
    ///   - locale: The locale that groups the counts and names the days; the reader's own unless a test passes one.
    /// - Returns: The sentence, or the two sentences, one after another.
    public static func scopeSummary(range: SemanticMapDateRange, mask: ScopeMask,
                                    locale: Locale = .autoupdatingCurrent) -> String {
        let dated = range.phrase(locale: locale)
        let holds = switch mask.documentCount {
        case 0:
            String(format: String(localized: "semanticMap.scope.range.none %@",
                                  defaultValue: "No document on the map is %@."), dated)
        case 1:
            String(format: String(localized: "semanticMap.scope.range.one %@",
                                  defaultValue: "In scope: the one document on the map %@."), dated)
        default:
            String(format: String(localized: "semanticMap.scope.range.many %@ %@ %@",
                                  defaultValue: "In scope: the %1$@ on the map %2$@, in %3$@."),
                   CountCopy.documents(mask.documentCount, locale: locale), dated,
                   CountCopy.volumes(mask.volumeCount, locale: locale))
        }
        guard mask.leftOutDocumentCount > 0 else { return holds }
        let leftOut = range.isOneDay
            ? CountCopy.phrase(
                mask.leftOutDocumentCount,
                one: String(localized: "semanticMap.scope.range.leftOut.day.one",
                            defaultValue: "The one dated to a span that runs past that day is left out."),
                many: String(localized: "semanticMap.scope.range.leftOut.day.many",
                             defaultValue: "The %@ dated to spans that run past that day are left out."),
                locale: locale)
            : CountCopy.phrase(
                mask.leftOutDocumentCount,
                one: String(localized: "semanticMap.scope.range.leftOut.one",
                            defaultValue: "The one dated to a span that runs past those days is left out."),
                many: String(localized: "semanticMap.scope.range.leftOut.many",
                             defaultValue: "The %@ dated to spans that run past those days are left out."),
                locale: locale)
        return holds + " " + leftOut
    }

    /// How much of the map a scope of the reader's own documents holds (L77, #2120): the sentence under the controls
    /// for a tag, a collection, a working corpus or a saved search, beside ``scopeSummary(documents:volumes:ofVolumes:)``.
    ///
    /// **It must not say "whole volumes"**, which the volumes' sentence must: the map lights only the set's own
    /// documents, so it names them as the set's. In order, it says the set's documents on the map and the volumes they
    /// fall in; how many of those are in volumes the device has not indexed, which a word cloud does not count, so that
    /// where the map's count differs from the set's word cloud's the line says why (decision 355); how many of its
    /// documents have no point on the map, where any has none (``ScopeMask/unplacedDocumentCount``); and, for a set read
    /// by a search, how many volumes the search ran over, since a search reaches only the volumes indexed on the device,
    /// and that only its first results are in scope where it stopped there. A set that has gone, or whose search could
    /// not run, has a sentence of its own and no count: nothing is in scope, and the map is not the whole series.
    ///
    /// - Parameters:
    ///   - reading: What the set came to when it was read.
    ///   - mask: The mask its documents made (``scopeMask(documentKeys:map:index:eraForVolume:)``).
    ///   - indexedVolumeIDs: The volumes the device has indexed, which a word cloud counts, or `nil` for a host that
    ///     counts no word cloud, whose line then says nothing of them.
    ///   - locale: The locale that groups the counts; the reader's own unless a test passes one.
    /// - Returns: The sentence, or the sentences, one after another.
    public static func scopeSummary(reading: SemanticMapScopeReading, mask: ScopeMask,
                                    indexedVolumeIDs: Set<String>?,
                                    locale: Locale = .autoupdatingCurrent) -> String {
        switch reading.source {
        case .gone:
            return goneSentence(reading.kind)
        case .linkedSearchGone:
            return String(localized: "semanticMap.scope.set.linkedSearchGone",
                          defaultValue: "The saved search this collection follows has been deleted, so nothing is in scope.")
        case .searchFailed:
            return String(localized: "semanticMap.scope.set.searchFailed",
                          defaultValue: "The saved search could not run on this device, so nothing is in scope.")
        case .record, .search:
            break
        }
        var sentences: [String] = []
        if mask.documentCount > 0 {
            sentences.append(String(format: inScopeFormat(reading.kind),
                                    CountCopy.documents(mask.documentCount, locale: locale),
                                    CountCopy.volumes(mask.volumeCount, locale: locale)))
            // Of those, the ones a word cloud of the same set does not count: it counts the text of what the device has
            // indexed, and the map draws the whole series (decision 355).
            let notIndexed = indexedVolumeIDs.map { indexed in
                mask.documentsByVolume.reduce(0) { $0 + (indexed.contains($1.key) ? 0 : $1.value) }
            } ?? 0
            if notIndexed == 1 {
                sentences.append(String(localized: "semanticMap.scope.set.notIndexed.one",
                                        defaultValue: "One of them is in a volume not indexed on this device, so a word cloud does not count it."))
            } else if notIndexed > 1 {
                sentences.append(String(format: String(localized: "semanticMap.scope.set.notIndexed.many %@",
                                                       defaultValue: "Of them, %@ are in volumes not indexed on this device, so a word cloud does not count them."),
                                        notIndexed.formatted(.number.locale(locale))))
            }
        } else {
            sentences.append(String(localized: "semanticMap.scope.empty",
                                    defaultValue: "No mapped documents in this scope."))
        }
        if mask.unplacedDocumentCount == 1 {
            sentences.append(String(localized: "semanticMap.scope.set.unplaced.one",
                                    defaultValue: "One of its documents has no point on the map."))
        } else if mask.unplacedDocumentCount > 1 {
            sentences.append(String(format: String(localized: "semanticMap.scope.set.unplaced.many %@",
                                                   defaultValue: "Of its documents, %@ have no point on the map."),
                                    mask.unplacedDocumentCount.formatted(.number.locale(locale))))
        }
        if case let .search(searchedVolumes, keptFirst) = reading.source {
            if searchedVolumes == 0 {
                sentences.append(String(localized: "semanticMap.scope.set.searchedNone",
                                        defaultValue: "No volume is indexed on this device, so the search found nothing."))
            } else {
                sentences.append(String(format: String(localized: "semanticMap.scope.set.searched %@",
                                                       defaultValue: "The search ran over the %@ indexed on this device."),
                                        CountCopy.volumes(searchedVolumes, locale: locale)))
            }
            if let keptFirst {
                sentences.append(String(format: String(localized: "semanticMap.scope.set.keptFirst %@",
                                                       defaultValue: "Only its first %@ results are in scope."),
                                        keptFirst.formatted(.number.locale(locale))))
            }
        }
        return sentences.joined(separator: " ")
    }

    /// The first sentence for a set with documents on the map: the set's documents, by its kind, and their volumes.
    ///
    /// - Parameter kind: The kind of set.
    /// - Returns: A format taking the documents' phrase and the volumes' phrase (`CountCopy`).
    private static func inScopeFormat(_ kind: SemanticMapScopeRecord.Kind) -> String {
        switch kind {
        case .tag:
            return String(localized: "semanticMap.scope.set.tag %@ %@",
                          defaultValue: "In scope: the tag’s %1$@ on the map, in %2$@.")
        case .collection:
            return String(localized: "semanticMap.scope.set.collection %@ %@",
                          defaultValue: "In scope: the collection’s %1$@ on the map, in %2$@.")
        case .workingCorpus:
            return String(localized: "semanticMap.scope.set.workingCorpus %@ %@",
                          defaultValue: "In scope: the working corpus’s %1$@ on the map, in %2$@.")
        case .savedSearch:
            return String(localized: "semanticMap.scope.set.savedSearch %@ %@",
                          defaultValue: "In scope: the saved search’s %1$@ on the map, in %2$@.")
        }
    }

    /// The sentence for a set whose record has gone: deleted here or on another device, so nothing is in scope.
    ///
    /// - Parameter kind: The kind of set.
    /// - Returns: The sentence.
    private static func goneSentence(_ kind: SemanticMapScopeRecord.Kind) -> String {
        switch kind {
        case .tag:
            return String(localized: "semanticMap.scope.set.gone.tag",
                          defaultValue: "This tag has been deleted, here or on another device, so nothing is in scope.")
        case .collection:
            return String(localized: "semanticMap.scope.set.gone.collection",
                          defaultValue: "This collection has been deleted, here or on another device, so nothing is in scope.")
        case .workingCorpus:
            return String(localized: "semanticMap.scope.set.gone.workingCorpus",
                          defaultValue: "This working corpus has been deleted, here or on another device, so nothing is in scope.")
        case .savedSearch:
            return String(localized: "semanticMap.scope.set.gone.savedSearch",
                          defaultValue: "This saved search has been deleted, here or on another device, so nothing is in scope.")
        }
    }

    /// The palette a lens draws with.
    ///
    /// Deliberately not one scheme for everything: `era` is ordered and gets a sequential ramp,
    /// `availability` is a two-state contrast, and `cluster` is categorical. Using a categorical
    /// palette for an ordered variable is the commonest way a map lies about its data.
    ///
    /// - Parameter lens: The active lens.
    /// - Returns: RGBA colours, palette-index ordered.
    public static func palette(for lens: SemanticMapLens) -> [SIMD4<Float>] {
        switch lens {
        case .cluster:
            // Slot 0 is the unclustered 28% — deliberately dim, so the regions read as figure and
            // the space between them as ground.
            return [SIMD4(0.35, 0.37, 0.42, 0.30)] + (1..<paletteSize).map { index in
                let hue = Float(index - 1) / Float(paletteSize - 1)
                return hsb(hue: hue, saturation: 0.55, brightness: 0.95, alpha: 0.72)
            }
        case .era:
            // A sequential ramp, dark to light, because era is ordered — but interpolated in
            // **OKLCh**, not in RGB, and the difference is the whole point.
            //
            // The RGB version mixed a blue (0.25, 0.45, 0.85) into a khaki (0.80, 0.80, 0.65) along
            // a straight line, and that line passes close to the grey axis. With only four eras the
            // two interior stops landed on (0.43, 0.57, 0.78) and (0.62, 0.68, 0.72) — a pair of
            // near-identical greys, which is exactly what a reader sees as "no contrast". Mixing two
            // colours on opposite sides of neutral always desaturates the middle; it is a property
            // of the space, not of the endpoints chosen.
            //
            // Interpolating lightness, chroma and HUE separately keeps the middle chromatic. The hue
            // runs *down* from indigo through teal and green to amber rather than taking the short
            // way round through magenta, so lightness climbs monotonically and no two stops share a
            // lightness — the ramp still reads as ordered in greyscale, and stays legible to a
            // reader with red-green colour blindness, for whom the whole path is one axis.
            return (0..<paletteSize).map { index in
                let steps = max(1, CoverageEra.allCases.count - 1)
                let t = Float(min(index, steps)) / Float(steps)
                return oklch(lightness: 0.32 + (0.90 - 0.32) * t,
                             chroma: 0.12 + (0.17 - 0.12) * t,
                             hueDegrees: 272 - 177 * t,
                             alpha: 0.78)
            }
        case .availability:
            return [SIMD4(0.34, 0.36, 0.40, 0.28), SIMD4(0.35, 0.78, 0.52, 0.80)]
                + Array(repeating: SIMD4(0.35, 0.78, 0.52, 0.80), count: paletteSize - 2)
        case .provenance:
            // Categorical, and deliberately NOT the cluster lens's even hue sweep: these eleven are
            // a named vocabulary a reader will look up in the legend, so the three central-file
            // categories are neighbouring blues — three filing systems that replaced one another,
            // the decimal file, the Subject-Numeric File of February 1963 and the Central Foreign
            // Policy File of July 1973 — presidential libraries and lot files take warm hues, and
            // "no source notes" keeps the dim achromatic slot every lens reserves for absence.
            //
            // One entry per `SourceProvenanceCategory.allCases` case, in that order, because the
            // colouring hands out slot 1 + a category's position there. The Subject-Numeric File's
            // blue (#1543) is inserted at index 1 and the two blues beside it are the ones the
            // lens already had, so a reader's memory of them holds; it sits one 0.06 step past the
            // decimal file's, as the Central Foreign Policy File's does on the other side.
            let hues: [Float] = [0.58, 0.64, 0.52, 0.08, 0.12, 0.95, 0.75, 0.32, 0.44, 0.68, 0.10]
            let saturations: [Float] = [0.70, 0.55, 0.55, 0.75, 0.85, 0.60, 0.65, 0.60, 0.55, 0.45, 0.12]
            // `unrecognized` is last, and it is deliberately the DIMMEST of the eleven rather than a
            // full-brightness hue. It wins 32 volumes — 4.5% of the plane — and it means *the parser
            // could not classify these notes*, so drawing it as confidently as "Presidential
            // Libraries" would put the map's loudest claim on its weakest evidence. The first draft
            // gave it saturation 0 at brightness 0.95, i.e. white: the brightest thing on screen.
            let brightnesses: [Float] = [0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.62]
            let categorical = zip(zip(hues, saturations), brightnesses).map { pair, brightness in
                hsb(hue: pair.0, saturation: pair.1, brightness: brightness, alpha: 0.75)
            }
            return ([SIMD4<Float>(0.35, 0.37, 0.42, 0.30)] + categorical
                + Array(repeating: SIMD4<Float>(0.35, 0.37, 0.42, 0.30), count: paletteSize))
                .prefix(paletteSize).map { $0 }
        }
    }

    /// Converts HSB to linear-ish RGBA for the palette.
    /// - Parameters:
    ///   - hue: 0–1.
    ///   - saturation: 0–1.
    ///   - brightness: 0–1.
    ///   - alpha: 0–1.
    /// - Returns: The RGBA colour.
    /// One stop of a perceptual ramp, given in OKLCh and returned as sRGB.
    ///
    /// OKLab is used rather than HSB because HSB's "brightness" is not lightness: a fully saturated
    /// yellow and a fully saturated blue at brightness 0.95 differ by more than half the visible
    /// lightness range, so a ramp built on it climbs unevenly and its middle stops crowd together.
    /// OKLab's L is close enough to perceived lightness that equal steps look equal, which is the
    /// only reason a four-stop ramp can be read as an order at all.
    ///
    /// Returned **gamma-encoded**, matching every other palette here: the renderer's pixel format is
    /// `.bgra8Unorm`, which performs no sRGB decode, so these values reach the screen as written.
    /// Out-of-gamut results are clamped per channel — at the chroma this ramp uses nothing clips,
    /// but a future edit that raises it should degrade to a duller colour rather than a wrapped one.
    ///
    /// - Parameters:
    ///   - lightness: OKLab L, 0…1.
    ///   - chroma: OKLab chroma. Roughly 0…0.4 for displayable colours.
    ///   - hueDegrees: OKLCh hue in degrees.
    ///   - alpha: Straight alpha, passed through untouched.
    /// - Returns: Gamma-encoded sRGB with the given alpha.
    public static func oklch(lightness: Float, chroma: Float, hueDegrees: Float, alpha: Float)
        -> SIMD4<Float> {
        let radians = hueDegrees * .pi / 180
        let a = chroma * cos(radians)
        let b = chroma * sin(radians)

        // OKLab -> LMS' -> LMS (Björn Ottosson's matrices).
        let l_ = lightness + 0.3963377774 * a + 0.2158037573 * b
        let m_ = lightness - 0.1055613458 * a - 0.0638541728 * b
        let s_ = lightness - 0.0894841775 * a - 1.2914855480 * b
        let l = l_ * l_ * l_, m = m_ * m_ * m_, s = s_ * s_ * s_

        // LMS -> linear sRGB.
        let red = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
        let green = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
        let blue = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s

        return SIMD4(gammaEncode(red), gammaEncode(green), gammaEncode(blue), alpha)
    }

    /// Linear sRGB to gamma-encoded sRGB, clamped into gamut.
    /// - Parameter value: One linear channel.
    /// - Returns: The encoded channel, 0…1.
    private static func gammaEncode(_ value: Float) -> Float {
        let clamped = min(max(value, 0), 1)
        return clamped <= 0.0031308
            ? 12.92 * clamped
            : 1.055 * pow(clamped, 1 / 2.4) - 0.055
    }

    public static func hsb(hue: Float, saturation: Float, brightness: Float, alpha: Float)
        -> SIMD4<Float> {
        let sector = (hue - hue.rounded(.down)) * 6
        let fraction = sector - sector.rounded(.down)
        let p = brightness * (1 - saturation)
        let q = brightness * (1 - saturation * fraction)
        let t = brightness * (1 - saturation * (1 - fraction))
        switch Int(sector) % 6 {
        case 0: return SIMD4(brightness, t, p, alpha)
        case 1: return SIMD4(q, brightness, p, alpha)
        case 2: return SIMD4(p, brightness, t, alpha)
        case 3: return SIMD4(p, q, brightness, alpha)
        case 4: return SIMD4(t, p, brightness, alpha)
        default: return SIMD4(brightness, p, q, alpha)
        }
    }
}

// MARK: - SemanticMapScopeReading

/// What one of the reader's own sets came to when it was read for the map (row L77 of the plan of record from
/// 2026-11-25, #2120): its documents' keys, and how they were read, which the scope's sentence says.
///
/// A host reads the set from its own records and hands the map this value: the keys go to
/// ``SemanticMapColouring/scopeMask(documentKeys:map:index:eraForVolume:)``, and the reading with the mask to
/// ``SemanticMapColouring/scopeSummary(reading:mask:indexedVolumeIDs:locale:)``. The map reads no text, so a set's keys are every
/// document its record names, those of volumes the device does not hold among them; only a search is bounded by the
/// device, since it runs over the volumes indexed there.
///
/// Version history:
///   1.0 — 2026-11-30: L77 — initial implementation
public struct SemanticMapScopeReading: Equatable, Sendable {

    /// How a set's documents were read.
    public enum Source: Equatable, Sendable {
        /// From the record itself: a tag's assignments, a collection's entries, a working corpus's keys.
        case record
        /// By a search on this device: a saved search, or the one a collection is linked to.
        ///
        /// `searchedVolumes` is how many volumes were indexed on the device when it ran, which is all a search reaches;
        /// `keptFirst` is the most results a search keeps, where it found that many and stopped there, and `nil` where
        /// it found fewer.
        case search(searchedVolumes: Int, keptFirst: Int?)
        /// The record has gone, deleted here or on another device: no documents, never the whole series.
        case gone
        /// The collection is there and the saved search it is linked to has gone: no documents.
        case linkedSearchGone
        /// The search could not run on this device: no documents.
        case searchFailed
    }

    /// The kind of set read.
    public let kind: SemanticMapScopeRecord.Kind
    /// Its documents, as `"volumeId/documentId"` keys: empty where it has none, and for a record that has gone or a
    /// search that could not run.
    public let documentKeys: [String]
    /// How they were read.
    public let source: Source

    /// A reading of a set.
    ///
    /// - Parameters:
    ///   - kind: The kind of set read.
    ///   - documentKeys: Its documents, as `"volumeId/documentId"` keys.
    ///   - source: How they were read.
    public init(kind: SemanticMapScopeRecord.Kind, documentKeys: [String], source: Source) {
        self.kind = kind
        self.documentKeys = documentKeys
        self.source = source
    }
}

// MARK: - SemanticMapTerm

/// A president's term, as a scope of the map holds it (row L97 of the plan of record from 2026-11-25, #2157).
///
/// **The rule is the administrations' profiles', so the scope's count is its profile's.** A document dated to a day is in
/// the term from the term's first day up to the day its successor's begins: the half-open interval
/// `AdministrationProfilesIndexGenerator` counts with. A document dated on the day the presidency changed is in the term
/// of the president in office when it was written, by the list both read (row L168, ``PresidentialHandovers``). A document
/// dated to a span is in every term the span meets, as the profiles count a range-dated document, and an undated document
/// is in none. So Theodore Roosevelt's scope holds his profile's 7,532 documents dated to a day and its 35 dated to a
/// span, 7,567 in all.
///
/// Version history:
///   1.0 — 2026-12-04: L97 — initial implementation
///   1.1 — 2026-12-22: L168 — `holds(_:listed:)`: a listed document of a shared day goes by the list
public struct SemanticMapTerm: Hashable, Sendable {
    /// The administration's id in the profiles index (`"kennedy"`, `"cleveland-1"`), which the map's request carries.
    public let administrationID: String
    /// The president, as the profiles index names them.
    public let president: String
    /// The term's first day, as the series counts days (``SeriesMapArtifacts/day(year:month:day:)``).
    public let firstDay: Int32
    /// The day the successor took office, the last this term reaches, or `nil` for the sitting administration. The two
    /// presidents share it: the term holds the documents of that day that the list gives it.
    public let endDay: Int32?

    /// A term.
    ///
    /// - Parameters:
    ///   - administrationID: The administration's id in the profiles index.
    ///   - president: The president.
    ///   - firstDay: The term's first day.
    ///   - endDay: The successor's first day, or `nil` for the sitting administration.
    public init(administrationID: String, president: String, firstDay: Int32, endDay: Int32?) {
        self.administrationID = administrationID
        self.president = president
        self.firstDay = firstDay
        self.endDay = endDay
    }

    /// The term an administration's profile gives, or `nil` where its dates are not days (`yyyy-MM-dd`) or it would end
    /// before it begins.
    ///
    /// - Parameter profile: The administration's profile, from the bundled profiles index.
    public init?(profile: AdministrationProfile) {
        guard let first = Self.day(iso: profile.start) else { return nil }
        var end: Int32?
        if let iso = profile.end {
            guard let day = Self.day(iso: iso), day > first else { return nil }
            end = day
        }
        self.init(administrationID: profile.id, president: profile.president, firstDay: first, endDay: end)
    }

    /// Whether a document dated `range` is in the term: dated to a day in it, or to a span that meets it. A document
    /// dated on the day the presidency changed is in the term its entry in the list names, whichever term the day begins
    /// (row L168). An entry for a document dated to a span changes nothing here: a span counts in every term it meets.
    ///
    /// - Parameters:
    ///   - range: The document's days, from the series' dates.
    ///   - listed: The document's entry in the list of the days two presidents share, or `nil`.
    /// - Returns: Whether the term holds it; never for an undated document.
    public func holds(_ range: SeriesMapArtifacts.DayRange, listed: PresidentialHandovers.Listing? = nil) -> Bool {
        guard range.isDated else { return false }
        // The list speaks for a document while it is still dated on the day it was read for.
        if let listed, listed.dating == .day, range.isSingleDay, range.first == Self.day(iso: listed.day) {
            return listed.administrationID == administrationID
        }
        if let endDay, range.first >= endDay { return false }
        return range.last >= firstDay
    }

    /// A profile's day, `yyyy-MM-dd`, as the series counts days.
    ///
    /// - Parameter iso: The day.
    /// - Returns: Its number, or `nil` where it is not a day.
    private static func day(iso: String) -> Int32? {
        let parts = iso.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              (1...12).contains(month), (1...31).contains(day) else { return nil }
        return SeriesMapArtifacts.day(year: year, month: month, day: day)
    }
}

// MARK: - SemanticMapDateRange

/// A range of days a reader chose for the map, its first and its last day included, as a scope of the map holds it (row
/// L179 of the plan of record from 2026-12-12, the owner's answer 757).
///
/// **A document is in the range when all its days are** (answer 896). One dated to a day is in it when that day is, and a
/// span when the whole span is. A president's term takes every span that meets it (``SemanticMapTerm``), because the
/// administrations' profiles count so; a term is years long, and a range can be a day. Most documents dated to a span are
/// editorial notes dated to their whole volume's years, so by the term's rule every day of 1962 would hold hundreds of
/// notes that say nothing of it.
///
/// Version history:
///   1.0 — 2026-12-25: row L179 — initial implementation
public struct SemanticMapDateRange: Codable, Hashable, Sendable {
    /// The first day, as the series counts days (``SeriesMapArtifacts/day(year:month:day:)``).
    public let firstDay: Int32
    /// The last day, which the range holds; never before ``firstDay``.
    public let lastDay: Int32

    /// The range between two days, both included, in whichever order they come.
    ///
    /// - Parameters:
    ///   - one: A day.
    ///   - other: The other.
    public init(_ one: Int32, _ other: Int32) {
        firstDay = min(one, other)
        lastDay = max(one, other)
    }

    /// The JSON's keys.
    private enum CodingKeys: String, CodingKey {
        case firstDay, lastDay
    }

    /// Reads a range from a payload, whose days could be in either order.
    ///
    /// - Parameter decoder: The payload.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(try values.decode(Int32.self, forKey: .firstDay), try values.decode(Int32.self, forKey: .lastDay))
    }

    /// Whether the range is a single day.
    public var isOneDay: Bool { firstDay == lastDay }

    /// Whether the range holds a document dated `days`: a day in it, or a span that lies inside it whole. Never an undated
    /// document.
    ///
    /// - Parameter days: The document's days, from the series' dates.
    /// - Returns: Whether it is in the range.
    public func holds(_ days: SeriesMapArtifacts.DayRange) -> Bool {
        days.isDated && days.first >= firstDay && days.last <= lastDay
    }

    /// Whether a document dated `days` meets the range and is left out of it, since its span runs past one of the range's
    /// ends or both.
    ///
    /// - Parameter days: The document's days, from the series' dates.
    /// - Returns: Whether the range leaves it out. Never for a document with no day in the range, which it has no reason to
    ///   speak of.
    public func leavesOut(_ days: SeriesMapArtifacts.DayRange) -> Bool {
        days.isDated && days.first <= lastDay && days.last >= firstDay && !holds(days)
    }

    /// The range's name, as the scope control and an export's facts line give it: "October 16 to 28, 1962", "October 16,
    /// 1962, to March 3, 1963", or, for one day, "October 22, 1962".
    ///
    /// Within one year the reader's region says which parts the two days share and in which order they stand, so the system
    /// writes them, and "to" takes the place of its dash: a British reader's is "16 to 28 October 1962". A region that
    /// joins them with another mark keeps it.
    ///
    /// - Parameter locale: The locale that names the days.
    /// - Returns: The name.
    public func name(locale: Locale = .autoupdatingCurrent) -> String {
        guard !isOneDay else { return SeriesMapsExport.dayName(firstDay, locale: locale) }
        func joined(_ first: String, _ last: String) -> String {
            String(format: String(localized: "semanticMap.scope.range.name %@ %@", defaultValue: "%1$@ to %2$@"), first, last)
        }
        guard SeriesMapArtifacts.civil(firstDay).year == SeriesMapArtifacts.civil(lastDay).year else {
            return joined(SeriesMapsExport.openingDayName(firstDay, locale: locale),
                          SeriesMapsExport.dayName(lastDay, locale: locale))
        }
        let written = SeriesMapsExport.dayRangeName(firstDay, lastDay, locale: locale)
        let parts = written.components(separatedBy: "\u{2013}").map { $0.trimmingCharacters(in: .whitespaces) }
        return parts.count == 2 ? joined(parts[0], parts[1]) : written
    }

    /// The range as the words that say which documents it holds: "dated from October 16 to 28, 1962", or "dated October 22,
    /// 1962". The map's line and a figure's plate read it.
    ///
    /// - Parameter locale: The locale that names the days.
    /// - Returns: The phrase.
    public func phrase(locale: Locale = .autoupdatingCurrent) -> String {
        String(format: isOneDay
               ? String(localized: "semanticMap.scope.range.dated.day %@", defaultValue: "dated %@")
               : String(localized: "semanticMap.scope.range.dated %@", defaultValue: "dated from %@"),
               name(locale: locale))
    }

    /// What a build before L179 calls the volumes it is sent in the range's place: "Volumes with documents dated from October
    /// 16 to 28, 1962" (``SemanticMapRequest/dateRange``). Such a build knows no document's date and draws those volumes
    /// whole, so the range's own name over them would say something false.
    ///
    /// - Parameter locale: The locale that names the days.
    /// - Returns: The name.
    public func volumesName(locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "semanticMap.scope.range.volumes %@", defaultValue: "Volumes with documents %@"),
               phrase(locale: locale))
    }

    /// What a request carries in the range's place for such a build: the volumes that hold a document of it, by that name.
    ///
    /// - Parameters:
    ///   - mask: The range's mask, or `nil` before the map has loaded.
    ///   - locale: The locale that names the days.
    /// - Returns: The volumes and the name, or neither for a range that holds nothing and before there is a mask: such a
    ///   build reads an empty list as the whole series, and would draw it all under the range's name.
    public func volumesInItsPlace(mask: SemanticMapColouring.ScopeMask?,
                                  locale: Locale = .autoupdatingCurrent) -> (ids: [String]?, name: String?) {
        let volumes = mask?.documentsByVolume.keys.sorted() ?? []
        return volumes.isEmpty ? (nil, nil) : (volumes, volumesName(locale: locale))
    }
}

// MARK: - SemanticMapDateChoice

/// A range of days as a reader moves its two ends, one picker for each (row L179).
///
/// **A day moved past the other takes the other along, for as long as it has to.** A picker sets a day one part at a time, by its
/// wheels or as it is typed, so it passes through days nobody meant: over October 16 to 28, 1962, a last day on its way to February
/// 1, 1963, is February 28, 1962, first. The first day goes there with it, and comes back to October 16 when the year is in. So the
/// day the reader chose in each picker is kept apart from the day it shows.
///
/// Version history:
///   1.0 — 2026-12-25: row L179 — initial implementation
public struct SemanticMapDateChoice: Equatable, Sendable {
    /// The range as it stands: the two days shown, which the maps are scoped to.
    public private(set) var range: SemanticMapDateRange
    /// The first day the reader chose, or was shown to start from.
    private var ownFirst: Int32
    /// The last.
    private var ownLast: Int32

    /// Starts from a range.
    ///
    /// - Parameter range: The range to show.
    public init(_ range: SemanticMapDateRange) {
        self.range = range
        ownFirst = range.firstDay
        ownLast = range.lastDay
    }

    /// Moves the first day. The last stands at the day the reader chose for it, or at this one if that is earlier.
    ///
    /// - Parameter day: The day.
    public mutating func setFirst(_ day: Int32) {
        ownFirst = day
        range = SemanticMapDateRange(day, max(ownLast, day))
    }

    /// Moves the last day. The first stands at the day the reader chose for it, or at this one if that is later.
    ///
    /// - Parameter day: The day.
    public mutating func setLast(_ day: Int32) {
        ownLast = day
        range = SemanticMapDateRange(min(ownFirst, day), day)
    }
}
