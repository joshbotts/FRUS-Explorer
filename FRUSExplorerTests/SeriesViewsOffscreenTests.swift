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

import CoreGraphics
import Foundation
import Metal
import MetalKit
import SwiftUI
import Testing
@testable import FRUSExplorer

/// Whether this host has a GPU, as `SemanticMapOffscreenTests` asks.
private let seriesOffscreenHasMetal = MTLCreateSystemDefaultDevice() != nil

/// The series views' pictures, read pixel by pixel (#2119, row L76): the graph's link layer through
/// the map's renderer, offscreen as a figure renders it, and the chronology's strips.
///
/// Each failure here would draw a plausible picture: a link layer that never draws leaves the points;
/// a scope that does not reach the links draws every line bright; a strip on the wrong scale is
/// still a chart. So each test reads the pixels where the claim lives, as
/// `SemanticMapOffscreenTests` does for the map.
///
/// **Every test line is sloped, and that is a measurement.** A line lying exactly on a pixel boundary draws no
/// fragment at all under the rasterizer's diamond-exit rule, and the first version of these tests drew every line
/// horizontally at a grid y that lands on one (y 30 is pixel row 70.0 on a 200-pixel plate): all four read the
/// ground, and one passed by doing so. A line rising 6 grid units across 120 crosses each column once, so the
/// column a test reads holds one of its fragments.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-03 (row L93): `labelsStayInFrame` over the kit's placement rule, which replaced the app's
///   1.2 — 2026-12-04 (row L97, #2159): a footnote's line alone, against the ground at the graph's whole extent and
///          closer in; footnotes gathered on one path, on the screen and in a figure; and a figure's line against the
///          Mac's screen's
///   1.3 — 2026-12-17 (row L137, #2245, the owner's answer 651): each decade's line under its own strip, at the
///          figure's width and a phone's (`eachLineSitsUnderItsStrip`); a figure's rows within the height it gives
///          them; and under a scope, what a decade with none of its documents says
///   1.4 — 2026-12-18 (row L147): the row a chosen day scrolls the strips to (`aDaysRowIsItsDecade`), which reads
///          no pixel; the strips' scroll itself is `ResearchRailMapsTests`' to watch
///   1.5 — 2026-12-18 (row L147, #2272): what a map window does with the map a reader chose from a document's rail
///          (`SeriesMapChoiceTests`), which draws nothing
///   1.6 — 2026-12-18 (row L147, #2272): the map's loader, asked four times at once, as a window opened on Timeline
///          asks it twice (`SeriesMapChoiceTests.everyCallerWaitsForTheMap`)
///   1.7 — 2026-12-25 (R14): each map's header at the largest text sizes (`SeriesMapsHeaderTests`), which draws nothing
///   1.8 — 2026-12-28 (row L181): the header's test keeps *Meaning*'s introduction in settings of its own, where it wrote
///         the app's
///   1.9 — 2026-12-28 (row L189): a label's second, narrower size (`aLabelIsCutOnlyWhereItHasNoPlace`), which draws nothing
@Suite("Series views — the graph's links and the chronology's strips, read by pixel", .serialized)
struct SeriesViewsOffscreenTests {

    // MARK: - Fixtures

    /// A renderer with points at the given places, framed, and a palette of one dim grey, so a lit
    /// pixel between two points is a link's.
    @MainActor
    private func renderer(points: [SIMD2<Int16>], flags: [UInt8]? = nil) -> SemanticMapRenderer? {
        guard let device = MTLCreateSystemDefaultDevice(),
              let renderer = SemanticMapRenderer(device: device) else { return nil }
        renderer.setPalette([SIMD4<Float>(0.3, 0.3, 0.3, 1)])
        renderer.setPoints(points.map { SemanticMapRenderer.MapPoint(position: $0, colourIndex: 0, flags: 0) })
        if let flags { renderer.setScopeFlags(flags) }
        renderer.pointSize = 4
        renderer.frameAll(extent: 100)
        return renderer
    }

    /// Uploads links given as (citing, cited) rows.
    @MainActor
    private func setLinks(_ renderer: SemanticMapRenderer, _ links: [(UInt32, UInt32)], footnotes: Int) {
        var flat: [UInt32] = []
        for (citing, cited) in links {
            flat.append(citing.littleEndian)
            flat.append(cited.littleEndian)
        }
        // A pair of zeros backs an empty list, so the pointer is never nil; the count says there are none.
        if flat.isEmpty { flat = [0, 0] }
        flat.withUnsafeBytes { raw in
            renderer.setLinks(pairs: raw.baseAddress!, count: links.count, footnotes: footnotes)
        }
    }

    /// Reads an image back as RGBA8.
    private func pixels(of image: CGImage) -> (data: [UInt8], width: Int, height: Int)? {
        let width = image.width, height = image.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &data, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return (data, width, height)
    }

    /// The brightest red, green and blue along a column's band of rows, where a horizontal line
    /// crosses it.
    private func peak(_ image: CGImage, x: Int, rows: ClosedRange<Int>) -> SIMD3<Int>? {
        guard let (data, width, height) = pixels(of: image) else { return nil }
        var best = SIMD3<Int>(0, 0, 0)
        for y in rows where y >= 0 && y < height {
            let i = (y * width + x) * 4
            let here = SIMD3<Int>(Int(data[i]), Int(data[i + 1]), Int(data[i + 2]))
            if here.x + here.y + here.z > best.x + best.y + best.z { best = here }
        }
        return best
    }

    /// The ground's colour, in bytes.
    private static let ground = SIMD3<Int>(15, 18, 23)

    // MARK: - The graph's links

    @Test("A link is drawn between its two documents: blue-grey in a footnote, amber in the text",
          .enabled(if: seriesOffscreenHasMetal))
    @MainActor
    func linksAreDrawnInTheirKindsColour() throws {
        let plate = CGSize(width: 400, height: 200)
        // Rows 0 and 1 on one line, rows 2 and 3 on another, each sloped (the suite's note).
        let renderer = try #require(renderer(points: [.init(-60, 27), .init(60, 33), .init(-60, -33), .init(60, -27)]))
        setLinks(renderer, [(0, 1), (2, 3)], footnotes: 1)
        #expect(renderer.uploadedLinkCount == 2)
        let image = try #require(renderer.renderOffscreen(pixelSize: plate, supersample: 1))
        // Midway, where no point is drawn: y 30 is row 70, y -30 is row 130.
        let footnote = try #require(peak(image, x: 200, rows: 66...74))
        let text = try #require(peak(image, x: 200, rows: 126...134))
        #expect(footnote.z > Self.ground.z + 10, "footnote \(footnote)")
        #expect(footnote.z > footnote.x, "a footnote's line is blue-grey: \(footnote)")
        #expect(text.x > 120 && text.x > text.z, "a text line is amber: \(text)")
        #expect(text.x > footnote.x, "the text's line is the brighter")
    }

    @Test("Under a scope a link inside it is bright, one leaving it dimmer, and one outside it ground",
          .enabled(if: seriesOffscreenHasMetal))
    @MainActor
    func aScopeReachesTheLinks() throws {
        let plate = CGSize(width: 400, height: 200)
        // Three text links on three lines: both ends in scope, the citing end alone, neither.
        let renderer = try #require(renderer(
            points: [.init(-60, 47), .init(60, 53), .init(-60, -3), .init(60, 3), .init(-60, -53), .init(60, -47)],
            flags: [0, 0, 0, 1, 1, 1]))
        setLinks(renderer, [(0, 1), (2, 3), (4, 5)], footnotes: 0)
        let image = try #require(renderer.renderOffscreen(pixelSize: plate, supersample: 1))
        let inside = try #require(peak(image, x: 200, rows: 46...54))
        let leaving = try #require(peak(image, x: 200, rows: 96...104))
        let outside = try #require(peak(image, x: 200, rows: 146...154))
        #expect(inside.x > leaving.x + 20, "inside \(inside), leaving \(leaving)")
        #expect(leaving.x > outside.x + 10, "leaving \(leaving), outside \(outside)")
        #expect(outside.x > Self.ground.x, "outside is ground, not gone: \(outside)")
        // Ground is grey: no amber left in it.
        #expect(abs(outside.x - outside.z) < 12, "outside \(outside)")
        // The scope cleared, every line is the same again.
        renderer.setScopeFlags([])
        let cleared = try #require(renderer.renderOffscreen(pixelSize: plate, supersample: 1))
        let clearedOutside = try #require(peak(cleared, x: 200, rows: 146...154))
        #expect(abs(clearedOutside.x - inside.x) <= 2, "cleared \(clearedOutside), inside \(inside)")
    }

    @Test("A figure's supersampled plate draws a link as bright as the screen's",
          .enabled(if: seriesOffscreenHasMetal))
    @MainActor
    func supersamplingKeepsALinksWeight() throws {
        let renderer = try #require(renderer(points: [.init(-60, -3), .init(60, 3)]))
        setLinks(renderer, [(0, 1)], footnotes: 0)
        let plate = CGSize(width: 400, height: 200)
        let once = try #require(renderer.renderOffscreen(pixelSize: plate, supersample: 1))
        let twice = try #require(renderer.renderOffscreen(pixelSize: plate, supersample: 2))
        let a = try #require(peak(once, x: 200, rows: 96...104))
        let b = try #require(peak(twice, x: 200, rows: 96...104))
        // The supersampled line covers part of a pixel once downsampled; its weight is raised to match.
        #expect(Double(b.x) > Double(a.x) * 0.6, "screen \(a), figure \(b)")
    }

    @Test("The map sets no links, and a renderer given none draws none",
          .enabled(if: seriesOffscreenHasMetal))
    @MainActor
    func theMapDrawsNoLinks() throws {
        let renderer = try #require(renderer(points: [.init(-60, -3), .init(60, 3)]))
        #expect(renderer.uploadedLinkCount == 0)
        setLinks(renderer, [], footnotes: 0)
        #expect(renderer.uploadedLinkCount == 0)
        let image = try #require(renderer.renderOffscreen(pixelSize: CGSize(width: 400, height: 200), supersample: 1))
        let mid = try #require(peak(image, x: 200, rows: 96...104))
        #expect(abs(mid.x - Self.ground.x) <= 3 && abs(mid.y - Self.ground.y) <= 3 && abs(mid.z - Self.ground.z) <= 3,
                "nothing between the points: \(mid)")
    }

    @Test("A graph label sits above its document and inside the frame, and a document out of frame is not named")
    func labelsStayInFrame() throws {
        // Since L93 the kit's rule places the labels (`SeriesGraph.LabelLayout`): L76's, which centred a label 18 points
        // above its document and left out the less cited of two within 150 by 30 points, named 3 of 10 (the sitting's A2).
        let size = CGSize(width: 600, height: 400)
        let label = CGSize(width: 150, height: 28)
        func place(_ anchor: CGPoint) -> SeriesGraph.LabelLayout.Placement? {
            SeriesGraph.LabelLayout.place([.init(rank: 1, anchor: anchor, size: label)], in: size).first
        }
        // In the middle: centred above the document, with no line.
        let middle = try #require(place(CGPoint(x: 300, y: 200)))
        #expect(middle.frame.midX == 300 && middle.frame.maxY == 190 && middle.leaderEnd == nil, "\(middle.frame)")
        // At the right and top edges: drawn inside them, beside the document, a line joining it.
        let corner = try #require(place(CGPoint(x: 595, y: 4)))
        #expect(corner.frame.maxX <= size.width - 4 && corner.frame.minY >= 4 && corner.leaderEnd != nil,
                "\(corner.frame)")
        // At the left edge: above it, kept inside the frame.
        let left = try #require(place(CGPoint(x: 2, y: 200)))
        #expect(left.frame.minX == SeriesGraph.LabelLayout.inset && left.leaderEnd == nil, "\(left.frame)")
        // Out of frame: no label.
        #expect(place(CGPoint(x: -1, y: 200)) == nil)
        #expect(place(CGPoint(x: 300, y: 401)) == nil)
    }

    /// A phone draws a name whole where there is room for it, and cuts it rather than leave it out (row L189).
    @Test("A label takes its narrower size only where its whole one has no place")
    func aLabelIsCutOnlyWhereItHasNoPlace() {
        let whole = CGSize(width: 240, height: 28), cut = CGSize(width: 120, height: 28)
        func widths(_ candidates: [SeriesGraph.LabelLayout.Candidate], in width: CGFloat) -> [CGFloat] {
            SeriesGraph.LabelLayout.place(candidates, in: CGSize(width: width, height: 160)).map(\.frame.width)
        }
        let middle = CGPoint(x: 100, y: 80)
        #expect(widths([.init(rank: 1, anchor: middle, size: whole, narrower: cut)], in: 300) == [240])
        #expect(widths([.init(rank: 1, anchor: middle, size: whole, narrower: cut)], in: 200) == [120])
        #expect(widths([.init(rank: 1, anchor: middle, size: whole)], in: 200).isEmpty)
        // Two documents drawn on top of one another share a label, as wide as the wider of the two at the sizes tried.
        #expect(widths([.init(rank: 1, anchor: middle, size: whole, narrower: cut),
                        .init(rank: 2, anchor: middle, size: CGSize(width: 150, height: 28))], in: 200) == [150])
    }

    // MARK: - A footnote's line on the Mac's screen (row L97, #2159)

    /// The WCAG contrast of a colour in bytes against the map's ground.
    private static func contrast(_ colour: SIMD3<Int>) -> Double {
        func luminance(_ colour: SIMD3<Int>) -> Double {
            func linear(_ byte: Int) -> Double {
                let value = Double(byte) / 255
                return value <= 0.040_45 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(colour.x) + 0.7152 * linear(colour.y) + 0.0722 * linear(colour.z)
        }
        let line = luminance(colour), ground = luminance(Self.ground)
        return (max(line, ground) + 0.05) / (min(line, ground) + 0.05)
    }

    /// One footnote's line alone, on a plate 400 pixels by 200, framed at `halfExtent`: its brightest pixel midway.
    ///
    /// At 30,000 the plate holds the graph's whole extent, as `SeriesViewsModel` frames it (`frameAll` over the
    /// layout's grid). The line's ends are 60 pixels either side of the middle at any framing, and it rises 6 pixels
    /// across them (the suite's note).
    @MainActor
    private func loneFootnoteLine(halfExtent: Float) throws -> SIMD3<Int> {
        let reach = Int16(halfExtent * 0.6), rise = Int16(halfExtent * 0.03)
        let renderer = try #require(renderer(points: [.init(-reach, -rise), .init(reach, rise)]))
        renderer.focus(on: SIMD2<Float>(0, 0), halfExtent: halfExtent)
        setLinks(renderer, [(0, 1)], footnotes: 1)
        let image = try #require(renderer.renderOffscreen(pixelSize: CGSize(width: 400, height: 200), supersample: 1))
        return try #require(peak(image, x: 200, rows: 96...104))
    }

    /// The finding (#2159): at the graph's whole extent a footnote's line, 0.11 of its colour added to the ground, came to
    /// 1.2:1 against it, and the Mac's screen, whose window holds the graph in fewer pixels than the website's image,
    /// showed the web as a few bright knots and nothing between them.
    @Test("A footnote's line alone reads against the ground at the graph's whole extent",
          .enabled(if: seriesOffscreenHasMetal))
    @MainActor
    func aLoneFootnoteLineReads() throws {
        let line = try loneFootnoteLine(halfExtent: 30_000)
        #expect(Self.contrast(line) >= 1.85, "\(line): \(Self.contrast(line)):1")
    }

    @Test("A footnote's line brightens as the camera closes in, until it reads as a line of the text does",
          .enabled(if: seriesOffscreenHasMetal))
    @MainActor
    func aFootnoteLineBrightensCloser() throws {
        let whole = try loneFootnoteLine(halfExtent: 30_000)
        let closer = try loneFootnoteLine(halfExtent: 1_500)
        #expect(Self.contrast(closer) >= 2.8, "\(closer): \(Self.contrast(closer)):1")
        #expect(Self.contrast(closer) > Self.contrast(whole) * 1.3,
                "whole \(whole) \(Self.contrast(whole)):1, closer \(closer) \(Self.contrast(closer)):1")
    }

    /// `count` footnotes' lines on one path through the middle of a plate of `plate` pixels, rendered at `supersample`
    /// as a figure is, framed at the graph's whole extent: the brightest pixel the path reaches across the plate's
    /// middle 65 columns.
    ///
    /// The widest of the middle columns, because a figure's plate is supersampled: its line is drawn a pixel wide in a
    /// texture twice the plate's size, and is brightest where it falls inside one of the plate's rows, and spread over
    /// two where it crosses between them. Across 65 columns the path rises by six of the texture's rows, so it falls
    /// inside one somewhere. On a plate drawn once, as the screen is, every pixel of the line is the same.
    @MainActor
    private func footnotes(_ count: Int, plate: CGSize, supersample: Int) throws -> SIMD3<Int> {
        let halfExtent: Float = 30_000
        let reach = Int16(halfExtent * 0.6), rise = Int16(halfExtent * 0.03)
        let renderer = try #require(renderer(points: [.init(-reach, -rise), .init(reach, rise)]))
        renderer.focus(on: SIMD2<Float>(0, 0), halfExtent: halfExtent)
        setLinks(renderer, Array(repeating: (0, 1), count: count), footnotes: count)
        let image = try #require(renderer.renderOffscreen(pixelSize: plate, supersample: supersample))
        let (data, width, height) = try #require(pixels(of: image))
        var brightest = SIMD3<Int>(0, 0, 0)
        for x in (width / 2 - 32)...(width / 2 + 32) {
            for y in (height / 2 - 6)...(height / 2 + 6) {
                let i = (y * width + x) * 4
                let here = SIMD3<Int>(Int(data[i]), Int(data[i + 1]), Int(data[i + 2]))
                if here.x + here.y + here.z > brightest.x + brightest.y + brightest.z { brightest = here }
            }
        }
        return brightest
    }

    /// The Mac's screen as the sitting of 2026-12-03 measured it, 2,220 pixels by 1,040 (#2159), drawn once.
    private static let macScreen = CGSize(width: 2_220, height: 1_040)

    /// The graph's figure's plate, as `exportGraphFigure` asks for it: the analytics figure's width less its margins
    /// and 900 points tall, at the exporter's scale of 2, and supersampled twice.
    private static let figurePlate = CGSize(width: 2 * (1_200 - 56), height: 2 * 900)

    /// The places where footnotes gather (#2159's *Done*): each line over another brightens the pixel toward white,
    /// blended as a screen, so ten read apart from three and thirty from ten, where lines added at the weights a line
    /// alone needs would clip to white at four or five and every gathering would read as one.
    @Test("Footnotes gathered on one path brighten it toward white, each gathering apart from the next",
          .enabled(if: seriesOffscreenHasMetal))
    @MainActor
    func gatheredFootnotesBrighten() throws {
        let plate = CGSize(width: 400, height: 200)
        let ladder = try [1, 3, 10, 30].map { Self.contrast(try footnotes($0, plate: plate, supersample: 1)) }
        #expect(ladder[0] < ladder[1] && ladder[1] < ladder[2] && ladder[2] < ladder[3], "\(ladder)")
        #expect(ladder[1] > ladder[0] * 2 && ladder[2] > ladder[1] * 2, "\(ladder)")
        #expect(ladder[2] >= 7, "ten footnotes on one path: \(ladder[2]):1")
    }

    /// The figure checked against the screen (#2159's *Done*). The figure's plate holds the graph in 1,800 pixels where
    /// the Mac's window holds it in 1,040, so a footnote's line there takes a little more weight by the rule, 0.47
    /// against 0.36; drawn in a texture twice the plate's size, at twice that, and averaged down, it is at least as
    /// bright at its core as the screen's.
    ///
    /// Its gatherings brighten too, but flatter than the screen's: the texture's pixels near white before they are
    /// averaged with the ground beside them, so ten lines on one path reach about 5:1 in the figure against 15:1 on the
    /// screen. Over the whole graph, where lines gather from every side, the brightest places agree, and the row's
    /// record gives the measure.
    @Test("A figure draws a footnote's line at least as bright as the Mac's screen does, and brightens where they gather",
          .enabled(if: seriesOffscreenHasMetal))
    @MainActor
    func aFigureDrawsFootnotesAsTheScreenDoes() throws {
        let screen = try footnotes(1, plate: Self.macScreen, supersample: 1)
        let figure = try footnotes(1, plate: Self.figurePlate, supersample: 2)
        #expect(Self.contrast(figure) >= Self.contrast(screen),
                "figure \(figure) \(Self.contrast(figure)):1, screen \(screen) \(Self.contrast(screen)):1")
        let ladder = try [1, 3, 10].map { Self.contrast(try footnotes($0, plate: Self.figurePlate, supersample: 2)) }
        #expect(ladder[0] < ladder[1] && ladder[1] < ladder[2], "\(ladder)")
    }

    // MARK: - The chronology's strips

    /// A day's number.
    private static func day(_ year: Int, _ month: Int, _ day: Int) -> Int32 {
        SeriesMapArtifacts.day(year: year, month: month, day: day)
    }

    /// 90 rows in the 1940s: 81 on 21 July 1945, the busiest day, and 9 on 2 August 1945.
    private static func dates() throws -> SeriesDates {
        let potsdam = day(1945, 7, 21), later = day(1945, 8, 2)
        let ranges = Array(repeating: SeriesMapArtifacts.DayRange(first: potsdam, last: potsdam), count: 81)
            + Array(repeating: SeriesMapArtifacts.DayRange(first: later, last: later), count: 9)
        return try SeriesDates(data: SeriesMapArtifacts.datesBinary(ranges: ranges,
                                                                     rowKeysDigest: Data(repeating: 1, count: 32)))
    }

    /// One opaque red for slot 0.
    private static let palette = [SIMD4<Float>(1, 0, 0, 1)]

    /// Rows of a column that are not ground, counted up from the baseline.
    private func columnHeight(_ image: CGImage, x: Int) -> (coloured: Int, grey: Int)? {
        guard let (data, width, height) = pixels(of: image) else { return nil }
        var coloured = 0, grey = 0
        for y in 0..<(height - 1) {
            let i = (y * width + x) * 4
            let (r, g, b) = (Int(data[i]), Int(data[i + 1]), Int(data[i + 2]))
            if r > 150 && g < 80 { coloured += 1 } else if r > 45 && abs(r - g) < 8 && abs(g - b) < 8 { grey += 1 }
        }
        return (coloured, grey)
    }

    @Test("A day's column rises with the square root of its documents against the series' busiest day")
    func columnsAreOnTheSquareRootScale() throws {
        let chronology = SeriesChronology(dates: try Self.dates(), colours: nil, scope: nil)
        let forties = try #require(chronology.rows.firstIndex { $0.decade == 1940 })
        let strips = SeriesChronologyRaster.strips(whole: chronology, scoped: nil, palette: Self.palette)
        #expect(strips.images.count == chronology.rows.count)
        let image = strips.images[forties]
        #expect(image.width == SeriesChronologyRaster.stripWidth && image.height == SeriesChronologyRaster.stripHeight)
        let first = chronology.rows[forties].firstDay
        let busiest = try #require(columnHeight(image, x: Int(Self.day(1945, 7, 21) - first)))
        let quieter = try #require(columnHeight(image, x: Int(Self.day(1945, 8, 2) - first)))
        let full = SeriesChronologyRaster.stripHeight - 1
        #expect(busiest.coloured == full)
        // 9 of 81 is a third of the height on the square-root scale.
        #expect(abs(quieter.coloured - full / 3) <= 1, "\(quieter.coloured) of \(full)")
    }

    @Test("Under a scope the series' column stands as grey ground and the scope's documents on it, at one scale")
    func aScopeStandsOnTheSeries() throws {
        let dates = try Self.dates()
        var scope = [UInt8](repeating: 1, count: 90)
        scope[0] = 0  // one of the 81 on the busiest day
        let whole = SeriesChronology(dates: dates, colours: nil, scope: nil)
        let scoped = SeriesChronology(dates: dates, colours: nil, scope: scope)
        let forties = try #require(whole.rows.firstIndex { $0.decade == 1940 })
        let strips = SeriesChronologyRaster.strips(whole: whole, scoped: scoped, palette: Self.palette)
        let x = Int(Self.day(1945, 7, 21) - whole.rows[forties].firstDay)
        let column = try #require(columnHeight(strips.images[forties], x: x))
        let full = SeriesChronologyRaster.stripHeight - 1
        // One of 81 is a ninth of the height; the rest of the series' column is ground.
        #expect(abs(column.coloured - Int((Double(full) / 9).rounded())) <= 1, "\(column)")
        #expect(column.coloured + column.grey == full, "\(column)")
        // The day out of scope is all ground.
        let other = try #require(columnHeight(strips.images[forties], x: Int(Self.day(1945, 8, 2)
                                                                              - whole.rows[forties].firstDay)))
        #expect(other.coloured == 0 && other.grey == Int((Double(full) / 3).rounded()), "\(other)")
    }

    @Test("A chosen day scrolls the strips to its decade's row, first day to last, and to no row outside them")
    func aDaysRowIsItsDecade() throws {
        // The fixture's last day is in 1945, so the rows run from the 1860s to the 1940s.
        let chronology = SeriesChronology(dates: try Self.dates(), colours: nil, scope: nil)
        #expect(chronology.rows.map(\.decade) == Array(stride(from: 1860, through: 1940, by: 10)))
        let decade = { (day: Int32?) in SeriesChronologyRows.decade(holding: day, in: chronology) }
        #expect(decade(Self.day(1945, 7, 21)) == 1940)
        #expect(decade(Self.day(1860, 1, 1)) == 1860)
        #expect(decade(Self.day(1939, 12, 31)) == 1930)
        #expect(decade(Self.day(1940, 1, 1)) == 1940)
        #expect(decade(Self.day(1949, 12, 31)) == 1940)
        #expect(decade(Self.day(1859, 12, 31)) == nil)
        #expect(decade(Self.day(1950, 1, 1)) == nil)
        #expect(decade(nil) == nil)
    }

    // MARK: - The chronology's rows (row L137, #2245)

    /// One flat blue for every strip, a colour no line, mark or ground is drawn in, so a row of pixels across the
    /// strips' column says whether it is a strip's, a line's or the ground's.
    private static func flatStrip() -> CGImage? {
        guard let context = CGContext(
            data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        return context.makeImage()
    }

    /// The rows as the view and the figure draw them, at a width, on the chronology's ground, read down the strips'
    /// column: where each strip lies, and every row of pixels a line's words reach, in points from the top.
    ///
    /// A strip is read at nine tenths of its width, and the words in its first two fifths, where every line starts.
    /// The busiest day's mark, over July 21, 1945, more than half way along its decade, and the decades' names, left
    /// of the strips, lie outside both.
    /// - Parameters:
    ///   - chronology: The decades.
    ///   - rowsWidth: The rows' width in points.
    /// - Returns: The strips' extents, top to bottom, the rows holding words, and the rows' height.
    @MainActor
    private func rowBands(_ chronology: SeriesChronology, rowsWidth: CGFloat)
        throws -> (strips: [ClosedRange<CGFloat>], words: [CGFloat], height: CGFloat) {
        let strip = try #require(Self.flatStrip())
        let strips = SeriesChronologyRaster.Strips(images: Array(repeating: strip, count: chronology.rows.count))
        let ground = SeriesChronologyRaster.ground
        let stripWidth = SeriesChronologyRows.stripWidth(forRowsWidth: rowsWidth)
        let renderer = ImageRenderer(content: SeriesChronologyRows(strips: strips, chronology: chronology,
                                                                   stripWidth: stripWidth)
            .frame(width: rowsWidth, alignment: .topLeading)
            .background(Color(red: Double(ground.x), green: Double(ground.y), blue: Double(ground.z))))
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        let (data, width, height) = try #require(pixels(of: image))
        let left = Int((SeriesChronologyRows.labelColumn + SeriesChronologyRows.spacing) * 2)
        let probe = left + Int(stripWidth * 0.9 * 2)
        let wordColumns = left..<(left + Int(stripWidth * 0.4 * 2))
        var extents: [ClosedRange<CGFloat>] = [], words: [CGFloat] = [], top: Int?
        for y in 0..<height {
            func colour(_ x: Int) -> (r: Int, g: Int, b: Int) {
                let i = (y * width + x) * 4
                return (Int(data[i]), Int(data[i + 1]), Int(data[i + 2]))
            }
            let here = colour(probe)
            let isStrip = here.b > 200 && here.r < 60 && here.g < 60
            if isStrip, top == nil { top = y }
            if !isStrip, let first = top {
                extents.append(CGFloat(first) / 2...CGFloat(y) / 2)
                top = nil
            }
            // A line's words are grey on the ground, a strip blue: a pixel lighter than the ground, and grey.
            if wordColumns.contains(where: { x in
                let pixel = colour(x)
                return pixel.r > 60 && abs(pixel.r - pixel.g) < 24 && abs(pixel.g - pixel.b) < 24
            }) {
                words.append(CGFloat(y) / 2)
            }
        }
        if let first = top { extents.append(CGFloat(first) / 2...CGFloat(height) / 2) }
        return (extents, words, CGFloat(height) / 2)
    }

    @Test("Each decade's line sits under its own strip, 4 points below it, and the next decade starts 10 points after")
    @MainActor
    func eachLineSitsUnderItsStrip() throws {
        let chronology = SeriesChronology(dates: try Self.dates(), colours: nil, scope: nil)
        // The figure's rows, inside its 12-point margins, and a phone's, where the 1940s' two labels stack.
        for rowsWidth: CGFloat in [AnalyticsFigureExporter.defaultWidth - 56 - 24, 402 - 32] {
            let (strips, words, _) = try rowBands(chronology, rowsWidth: rowsWidth)
            try #require(strips.count == chronology.rows.count, "\(rowsWidth): \(strips.count) strips")
            let above = words.filter { $0 < strips[0].lowerBound }
            #expect(above.isEmpty, "\(rowsWidth): a line sits above the 1860s' strip, from \(above.first ?? 0) pt")
            for (index, strip) in strips.enumerated() {
                let decade = SeriesMapsExport.decadeName(chronology.rows[index].decade)
                let next = index + 1 < strips.count ? strips[index + 1].lowerBound : .infinity
                let line = words.filter { $0 > strip.upperBound && $0 < next }
                guard let first = line.min(), let last = line.max() else {
                    Issue.record("\(rowsWidth): no line under the \(decade)' strip")
                    continue
                }
                // The line's frame starts 4 points under the strip, and its first words a few points into it.
                let gap = first - strip.upperBound
                #expect(gap <= 9, "\(rowsWidth): the line under the \(decade)' strip starts \(gap) pt below it")
                // The next decade starts 10 points after the line, and its strip after the mark's lane.
                if next.isFinite {
                    let after = next - last
                    #expect(after >= 18, "\(rowsWidth): the \(decade)' line ends \(after) pt above the next strip")
                }
            }
        }
    }

    @Test("A figure's rows keep within the height it gives a row, with each line under its strip")
    @MainActor
    func aFiguresRowsFitItsHeight() throws {
        let chronology = SeriesChronology(dates: try Self.dates(), colours: nil, scope: nil)
        let (strips, _, height) = try rowBands(chronology, rowsWidth: AnalyticsFigureExporter.defaultWidth - 56 - 24)
        try #require(strips.count == chronology.rows.count)
        let perRow = SeriesChronologyRows.height(rows: 2) - SeriesChronologyRows.height(rows: 1)
        let pitches = zip(strips, strips.dropFirst()).map { $1.lowerBound - $0.lowerBound }
        print("[SeriesViewsOffscreenTests] the figure's rows are \(Set(pitches).sorted()) pt apart, of \(perRow)")
        #expect(pitches.allSatisfy { $0 <= perRow }, "\(pitches)")
        let allowed = SeriesChronologyRows.height(rows: chronology.rows.count)
        #expect(height <= allowed, "the rows take \(height) pt, and the figure gives them \(allowed)")
    }

    @Test("Under a scope a decade with none of its documents says so; over the whole series, that none is placed")
    func anEmptyDecadeSaysWhatItLacks() throws {
        let dates = try Self.dates()
        var scope = [UInt8](repeating: 1, count: 90)
        scope[0] = 0
        let whole = SeriesChronology(dates: dates, colours: nil, scope: nil)
        let scoped = SeriesChronology(dates: dates, colours: nil, scope: scope)
        // The strips say which they are, as the view's model and the figure take them.
        #expect(!SeriesChronologyRaster.strips(whole: whole, scoped: nil, palette: Self.palette).isScoped)
        #expect(SeriesChronologyRaster.strips(whole: whole, scoped: scoped, palette: Self.palette).isScoped)
        let empty = try #require(scoped.rows.first { $0.documents == 0 })
        #expect(SeriesChronologyRows.labels(empty, isScoped: true) == ["No document in scope placed in this decade"])
        #expect(SeriesChronologyRows.labels(empty, isScoped: false) == ["No document placed in this decade"])
        // A decade with documents names its densest month and its busiest day, either way.
        let forties = try #require(scoped.rows.first { $0.decade == 1940 })
        let labels = SeriesChronologyRows.labels(forties, isScoped: true)
        #expect(labels.count == 2 && labels == SeriesChronologyRows.labels(forties, isScoped: false), "\(labels)")
    }
}

/// What the morning sitting of 2026-12-03 found the series views drawing wrong (row L93): the graph naming three of
/// its ten most cited at a 1,110-point window, its figure saying it named "the 3 most cited" while they were ranks 1, 2
/// and 5 (A2); a name cut twice, "The Conference of Berlin…otsdam… · 1945 Berlin v2" (A3); the chronology's
/// busiest-day mark drawn on its row's line, "16▼7 documents" (A4); and a document opened from a card under its
/// volume's title in the Mac window's centre (D1). Each failed on `v2`'s code at the row's first commit, `0589e1ba`.
///
/// Version history:
///   1.0 — 2026-12-03 (row L93): initial implementation
///   1.1 — 2026-12-05 (row L100): the labels off the key (`SeriesGraphKey.box`) at the figure's size and the two
///          windows (`labelsKeepClearOfOneAnother`)
///   1.2 — 2026-12-17 (row L137, #2245): the busiest day's mark keeps to its lane above its strip, the row's line
///          being under the strip since then (`busiestDayMarkHasItsOwnLane`)
///   1.3 — 2026-12-28 (row L189, the owner's answer 760): the names historians use, on the labels, on the card and for
///          VoiceOver; and a figure's labels measured at the text size it is drawn at
@Suite("Series views — what the graph names, the chronology's mark and the reader's entry (L93)", .serialized)
@MainActor
struct SeriesViewsSittingTests {

    /// The sitting's window, 1,110 points wide, its graph a little over half as tall.
    private static let sittingFrame = CGSize(width: 1_110, height: 600)

    /// The views' model over the bundled series maps, loaded and framed on the whole graph.
    private func preparedModel() async throws -> SeriesViewsModel {
        let model = SeriesViewsModel()
        await model.prepare()
        try #require(model.maps != nil, "the bundled series maps did not load: \(model.unavailable ?? "no reason")")
        return model
    }

    /// The graph's labels for a frame, its volumes named as the window names them.
    private func labels(_ model: SeriesViewsModel, size: CGSize) -> [SeriesGraphLabel] {
        let manifest = ManifestStore()
        return SeriesGraphLabels.labels(model: model, size: size, volumeLabel: { volumeID in
            manifest.entry(forVolumeId: volumeID).map(SeriesGraphLabels.volumeLabelParts(for:))
        })
    }

    @Test("At the sitting's window the graph names its ten most cited, so its figure can say which",
          .enabled(if: seriesOffscreenHasMetal))
    func graphNamesItsTenMostCited() async throws {
        let model = try await preparedModel()
        #expect(model.mostCited.count == SeriesViewsModel.labelledDocumentLimit)
        let ranks = SeriesGraphLabels.ranks(labels(model, size: Self.sittingFrame))
        #expect(ranks == Array(1...SeriesViewsModel.labelledDocumentLimit), "the graph names ranks \(ranks)")
    }

    @Test("At the figure's size and a narrow window, the labels lie in the frame, on no other label and off the key",
          .enabled(if: seriesOffscreenHasMetal))
    func labelsKeepClearOfOneAnother() async throws {
        let model = try await preparedModel()
        for size in [CGSize(width: 1_144, height: 900), Self.sittingFrame, CGSize(width: 640, height: 400)] {
            let placed = labels(model, size: size)
            #expect(!placed.isEmpty, "\(size): nothing named")
            for label in placed {
                #expect(label.frame.minX >= 0 && label.frame.minY >= 0
                        && label.frame.maxX <= size.width && label.frame.maxY <= size.height,
                        "\(size): \(label.frame) leaves the frame")
                for other in placed where other.id != label.id {
                    #expect(!label.frame.intersects(other.frame), "\(size): \(label.frame) lies on \(other.frame)")
                }
                // L100: the key, which the screen and the figure draw in the graph's corner, lies on no label.
                #expect(!label.frame.intersects(SeriesGraphKey.box), "\(size): \(label.frame) lies on the key")
                // A label beside its documents is joined to each by a line; one above them needs none.
                if let end = label.leaderEnd {
                    #expect(end.x == label.frame.minX || end.x == label.frame.maxX, "\(size): \(end) \(label.frame)")
                }
            }
        }
    }

    @Test("A name on the graph keeps its volume's tag whole, and its topic arrives uncut, for its label to cut once")
    func aNameIsCutOnce() throws {
        let berlin = try #require(ManifestStore().entry(forVolumeId: "frus1945Berlinv02"))
        let parts = SeriesGraphLabels.volumeLabelParts(for: berlin)
        #expect(!parts.topic.contains("…"), "the topic arrives cut: \(parts.topic)")
        // The topic leaves the title's year to the tag, as `VolumeLabels.volumeTopic(from:)` always has.
        #expect(parts.topic == "The Conference of Berlin (The Potsdam Conference)", "\(parts.topic)")
        #expect(parts.tag == "1945 Berlin v2", "\(parts.tag)")
    }

    // MARK: The names historians use (row L189, the owner's answer 760)

    /// A label gives the name and its year over the count, and leaves the volume and the id to VoiceOver and the card. Kept on
    /// the label, the id alone took back all the room the name made on an iPhone SE.
    @Test("A label names a document as historians do, and VoiceOver has its volume and its id as well")
    func aLabelNamesADocumentAsHistoriansDo() async throws {
        let model = try await preparedModel()
        let manifest = ManifestStore()
        let named = SeriesGraphLabels.named(model: model, volumeLabel: { volumeID in
            manifest.entry(forVolumeId: volumeID).map(SeriesGraphLabels.volumeLabelParts(for:))
        })
        let first = try #require(named.first)
        let entry = first.entry()
        #expect(entry.line == "Atlantic Charter, 1941" && entry.topic == "Atlantic Charter" && entry.tag == "1941")
        #expect(entry.detail == first.citedBy && !entry.detail.contains("d372"), "\(entry.detail)")
        #expect(first.name.hasPrefix("Atlantic Charter, 1941. ") && first.name.hasSuffix(" · 1941 v1 · d372"), "\(first.name)")
        // Every one of the series' ten has a name, and none of them shares it with another of the ten.
        #expect(named.allSatisfy { $0.known != nil && !$0.sharesItsName })
        // A document with no name keeps its volume's topic and tag, and its id before its count.
        let plain = SeriesGraphLabels.Named(row: 1, rank: 2, name: "", topic: "Vietnam, 1962", tag: "1961-63 v2",
                                            documentID: "d309", citedBy: "Cited by 4 documents", known: nil, sharesItsName: false)
        #expect(plain.entry().line == "Vietnam, 1962 · 1961-63 v2" && plain.entry().detail == "d309 · Cited by 4 documents")
        // Two of a scope's ten by one name, as the Yalta communiqué's two printings, each have their volume after it.
        let yalta = SeriesDocumentNames.name(volumeID: "frus1945Malta", documentID: "d500")
        let shared = SeriesGraphLabels.Named(row: 1, rank: 2, name: "", topic: "Conferences at Malta and Yalta", tag: "1945 Malta",
                                             documentID: "d500", citedBy: "Cited by 84 documents", known: yalta, sharesItsName: true)
        #expect(shared.entry().line == "Yalta communiqué, 1945 · 1945 Malta")
    }

    /// A figure is drawn at the standard text size whatever the reader's (`AnalyticsFigureCanvas`), and its labels were
    /// measured at the reader's: at the largest, labels four times too large took the room of others.
    @Test("A figure names its ten at every text size of the reader's, and its labels are measured at its own",
          .enabled(if: seriesOffscreenHasMetal))
    func aFigureIsMeasuredAtItsOwnTextSize() async throws {
        let model = try await preparedModel()
        let size = CGSize(width: 1_144, height: 900)
        func labels(_ textSize: DynamicTypeSize?) -> [SeriesGraphLabel] {
            SeriesGraphLabels.labels(model: model, size: size, textSize: textSize, volumeLabel: { _ in nil })
        }
        let standard = labels(.large), largest = labels(.accessibility5)
        #expect(SeriesGraphLabels.ranks(standard) == Array(1...SeriesViewsModel.labelledDocumentLimit))
        // One document's label at the largest text size is taller than two documents' at the standard one.
        let tallest = try #require(standard.map(\.frame.height).max()), shortest = try #require(largest.map(\.frame.height).min())
        #expect(shortest > tallest, "\(shortest) and \(tallest)")
    }

    /// In a graph 650 points wide, the narrowest in which a volume's topic may take its 260. At those 260 eleven of the table's
    /// names lost their last letters on every screen.
    @Test("Every name in the table fits whole on an iPad, on the Mac and in a figure")
    func everyNameIsWholeOnAWideGraph() {
        let widest = 650 * SeriesGraphLabels.maximumShareForAName
        let cut = SeriesDocumentNames.all.map(\.title).filter { SeriesGraphLabels.nameSize($0, at: .large).width > widest }
        #expect(cut.isEmpty, "too long for a label: \(cut)")
    }

    @Test("The graph's card gives a document's name and its volume, and its lists give both")
    func theCardGivesBoth() {
        let known = SeriesDocumentNames.name(volumeID: "frus1941v01", documentID: "d372")
        var document = SeriesCardDocument(
            row: 0, volumeID: "frus1941v01", documentID: "d372", topic: "General, The Soviet Union", tag: "1941 v1",
            headline: "Foreign Relations of the United States, 1941, General, The Soviet Union, Volume I · d372",
            isOnDevice: true, known: known)
        let line = SeriesDocumentNameLine(onTheGraph: document)
        #expect(line.topic == "Atlantic Charter" && line.separator == ", " && line.tail == "1941 · 1941 v1 · d372")
        // The cross-reference graph's window is titled as it was, by the volume and the id.
        #expect(document.graphEntry.header == document.headline)
        document.known = nil
        let plain = SeriesDocumentNameLine(onTheGraph: document)
        #expect(plain.topic == "General, The Soviet Union" && plain.separator == " · " && plain.tail == "1941 v1 · d372")
    }

    @Test("The busiest day's mark sits in its lane above its strip, clear of the strip and of the row above")
    func busiestDayMarkHasItsOwnLane() {
        let top = SeriesChronologyRows.markerLift + SeriesChronologyRows.markerSize / 2
        let bottom = SeriesChronologyRows.markerLift - SeriesChronologyRows.markerSize / 2
        // Since row L137 (#2245) the lane is the strip's own, above it, and the line above the lane is the row
        // above's, under its strip, a row's spacing further up.
        #expect(top < SeriesChronologyRows.markerLane,
                "the mark reaches \(top) pt above the strip, and its lane \(SeriesChronologyRows.markerLane) pt")
        #expect(bottom > 0, "the mark reaches \(bottom) pt above the strip's top")
    }

    @Test("A document opened from a card carries its heading, never its volume's title")
    func aCardOpensUnderItsHeading() {
        let entry = SeriesMapsReaderEntry.entry(
            volumeID: "frus1961-63v02", documentID: "d309",
            heading: "  309. Telegram From the Embassy in Vietnam to the Department of State\n")
        #expect(entry.header == "309. Telegram From the Embassy in Vietnam to the Department of State")
        #expect(entry.volumeId == "frus1961-63v02" && entry.documentId == "d309")
    }

    @Test("A document whose heading the index does not hold opens with none, which the reader names by its id")
    func aCardOpensWithNoHeadingWithoutTheIndex() {
        let entry = SeriesMapsReaderEntry.entry(volumeID: "frus1961-63v02", documentID: "d309", heading: nil)
        #expect(entry.header.isEmpty, "\(entry.header)")
    }

    @Test("Only the cross-reference graph's window takes a card's headline, the volume's title and the id")
    func theGraphKeepsTheHeadline() {
        let document = SeriesCardDocument(
            row: 0, volumeID: "frus1961-63v02", documentID: "d309", topic: "Vietnam, 1962", tag: "1961-63 v2",
            headline: "Foreign Relations of the United States, 1961–1963, Volume II, Vietnam, 1962 · d309",
            isOnDevice: true)
        #expect(document.graphEntry.header == document.headline)
        #expect(document.labelTail == "1961-63 v2 · d309")
    }
}

/// The cross-reference graph's names on a phone (row L100, the owner's answer 178). A label takes at most two fifths
/// of the graph's width (`SeriesGraphLabels.maximumWidth(for:)`), about 160 points on an iPhone's 402, where 260 was
/// two thirds of the screen; an iPad, the Mac and a figure, drawn 1,144 points wide, keep 260. At each phone's
/// whole-series frame, as `SeriesMapsViewsTests` reads the graph's frame held upright, the labels lie inside the frame
/// and on no other label, and the share names no fewer of the ten most cited than 260 would: the reason for it. At
/// those frames and with a document's card open under the graph, no label lies on the key (`SeriesGraphKey.box`). And
/// a figure made at each of those frames names a small scope's documents clear of the rings the plate draws around them
/// (#2265, row L137).
///
/// Version history:
///   1.0 — 2026-12-04 (row L100): initial implementation
///   1.1 — 2026-12-05 (row L100): no label on the key, at each phone's frame with a document's card open and without,
///          where on an iPhone SE (3rd generation) the key lay on two names at the whole series
///   1.2 — 2026-12-05 (row L100): the phones' frames measured again with the bar's title inline, each the height of the
///          bar's empty band taller (the owner's question)
///   1.3 — 2026-12-17 (row L137, #2265): a figure made at a phone's frame names a marked document clear of its ring
@Suite("Series views — the graph's names on a phone (L100)", .serialized)
@MainActor
struct SeriesViewsPhoneTests {

    /// The graph's frame held upright on an iPhone 17 and on an iPhone SE (3rd generation), the drawing above its line
    /// with no card open, from the `[SeriesMapsViewsTests] the graph` lines of the UI suite's runs on the two phones
    /// under iOS 27.0 at `bbad6b2b` (2026-12-05), the bar's title inline: the view, 404 and 272 points high, less its
    /// line, 26.33 and 26.5. Under the bar's empty band, before it, the views were 352 and 220 points high.
    private static let phoneFrames = [CGSize(width: 402, height: 377.67), CGSize(width: 375, height: 245.5)]
    /// The same with a document's card open under the graph, from the same lines: the drawing above its line, with the
    /// card. Under the band, 238.67 and 107.
    private static let phoneFramesWithACard = [CGSize(width: 402, height: 290.67), CGSize(width: 375, height: 177)]

    @Test("A label's widest is two fifths of a phone's graph, and 260 points from a frame 650 wide")
    func aLabelTakesAShareOfTheWidth() {
        #expect(SeriesGraphLabels.maximumWidth(for: CGSize(width: 402, height: 350)) == 160)
        #expect(SeriesGraphLabels.maximumWidth(for: CGSize(width: 375, height: 210)) == 150)
        let widest: CGFloat = SeriesGraphLabels.maximumWidth
        #expect(SeriesGraphLabels.maximumWidth(for: CGSize(width: 650, height: 400)) == widest)
        #expect(SeriesGraphLabels.maximumWidth(for: CGSize(width: 1_144, height: 900)) == widest)
    }

    @Test("At a phone's frame the labels keep inside it and clear of one another, and name no fewer than 260 would",
          .enabled(if: seriesOffscreenHasMetal))
    func aPhoneGraphNamesNoFewer() async throws {
        let model = SeriesViewsModel()
        await model.prepare()
        try #require(model.maps != nil, "the bundled series maps did not load: \(model.unavailable ?? "no reason")")
        let manifest = ManifestStore()
        let volumeLabel: (String) -> VolumeLabelParts? = { volumeID in
            manifest.entry(forVolumeId: volumeID).map(SeriesGraphLabels.volumeLabelParts(for:))
        }
        for size in Self.phoneFrames {
            let placed = SeriesGraphLabels.labels(model: model, size: size, volumeLabel: volumeLabel)
            let wide = SeriesGraphLabels.labels(model: model, size: size,
                                                maximumLabelWidth: SeriesGraphLabels.maximumWidth,
                                                volumeLabel: volumeLabel)
            let ranks = SeriesGraphLabels.ranks(placed)
            let wideRanks = SeriesGraphLabels.ranks(wide)
            print("[SeriesViewsPhoneTests] at \(size) the graph names ranks \(ranks), and at 260 points \(wideRanks)")
            #expect(!ranks.isEmpty, "\(size): nothing named")
            #expect(ranks.count >= wideRanks.count, "\(size): the share names \(ranks), and 260 points \(wideRanks)")
            for label in placed {
                #expect(label.frame.minX >= 0 && label.frame.minY >= 0
                        && label.frame.maxX <= size.width && label.frame.maxY <= size.height,
                        "\(size): \(label.frame) leaves the frame")
                for other in placed where other.id != label.id {
                    #expect(!label.frame.intersects(other.frame), "\(size): \(label.frame) lies on \(other.frame)")
                }
            }
        }
    }

    /// By its volume and its id the graph named one of the ten most cited on an iPhone SE, "General, The Soviet… · 1941 v1"
    /// over "d372 · Cited by 161 documents", for want of room (row L189, the owner's answer 760).
    @Test("By the names historians use, both phones' graphs name six of the ten most cited", .enabled(if: seriesOffscreenHasMetal))
    func aPhoneGraphNamesSix() async throws {
        let model = SeriesViewsModel()
        await model.prepare()
        try #require(model.maps != nil, "the bundled series maps did not load: \(model.unavailable ?? "no reason")")
        for size in Self.phoneFrames {
            let placed = SeriesGraphLabels.labels(model: model, size: size, volumeLabel: { _ in nil })
            #expect(SeriesGraphLabels.ranks(placed).count >= 6, "\(size): \(SeriesGraphLabels.ranks(placed))")
        }
        // On an iPhone 17 each of the six has room for its name whole: *Declaration by United Nations, 1942* takes more than the
        // two fifths of the graph that a volume's topic is cut to.
        let size = Self.phoneFrames[0], widest = SeriesGraphLabels.maximumWidth(for: size)
        let widths = SeriesGraphLabels.labels(model: model, size: size, volumeLabel: { _ in nil }).map(\.frame.width)
        #expect(widths.contains { $0 > widest }, "\(widths) are all within \(widest)")
    }

    @Test("At a phone's frame, with a document's card open under the graph and without, no label lies on the key",
          .enabled(if: seriesOffscreenHasMetal))
    func noLabelLiesOnTheKey() async throws {
        let model = SeriesViewsModel()
        await model.prepare()
        try #require(model.maps != nil, "the bundled series maps did not load: \(model.unavailable ?? "no reason")")
        let manifest = ManifestStore()
        let key = SeriesGraphKey.box
        for size in Self.phoneFrames + Self.phoneFramesWithACard {
            let placed = SeriesGraphLabels.labels(model: model, size: size, volumeLabel: { volumeID in
                manifest.entry(forVolumeId: volumeID).map(SeriesGraphLabels.volumeLabelParts(for:))
            })
            let ranks = SeriesGraphLabels.ranks(placed)
            print("[SeriesViewsPhoneTests] at \(size), its key \(key), the graph names ranks \(ranks)")
            for label in placed {
                #expect(!label.frame.intersects(key), "\(size): \(label.frame) lies on the key \(key)")
            }
        }
    }

    // MARK: - A figure's labels and the scope's rings (#2265, row L137)

    /// The figure's plate, in points, as `exportGraphFigure` draws it.
    private static let figurePlate = CGSize(width: AnalyticsFigureExporter.defaultWidth - 56, height: 900)

    /// Three documents cited a few times each, drawn at least 250 points apart and 200 points or more inside the
    /// figure's plate, so each is named above its own ring and no bright line lies on it.
    private static func threeApart(_ model: SeriesViewsModel) -> [Int] {
        var chosen: [(row: Int, at: CGPoint)] = []
        for row in model.citedBy.indices where row < model.graphPositions.count && (1...5).contains(model.citedBy[row]) {
            let grid = model.graphPositions[row]
            let at = SemanticMapLabelLayout.project(SIMD2<Float>(Float(grid.x), Float(grid.y)),
                                                    camera: model.graphCamera, size: figurePlate)
            guard at.x > 300, at.x < figurePlate.width - 300, at.y > 200, at.y < figurePlate.height - 200,
                  chosen.allSatisfy({ hypot($0.at.x - at.x, $0.at.y - at.y) >= 250 }) else { continue }
            chosen.append((row: row, at: at))
            if chosen.count == 3 { break }
        }
        return chosen.map(\.row)
    }

    /// An image's pixels as RGBA bytes, its first row its top.
    private static func rgba(_ image: CGImage) -> (data: [UInt8], width: Int, height: Int)? {
        let width = image.width, height = image.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &data, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return (data, width, height)
    }

    /// How far above a marked document its ring reaches, in the plate's points, as the plate draws it: going up from the
    /// document, the outer edge of the first light run, which is the ring's, since the marker's core is in the lens's
    /// colour and the gap between them shows the map (`semanticMapMarkerFragment`).
    private static func ringRadius(_ image: (data: [UInt8], width: Int, height: Int), at anchor: CGPoint,
                                   scale: CGFloat) -> CGFloat? {
        let x = Int((anchor.x * scale).rounded()), centre = Int((anchor.y * scale).rounded())
        guard x >= 0, x < image.width, centre >= 0, centre < image.height else { return nil }
        var inRing = false
        for y in stride(from: centre, through: max(0, centre - 200), by: -1) {
            let i = (y * image.width + x) * 4
            let light = image.data[i] >= 180 && image.data[i + 1] >= 180 && image.data[i + 2] >= 180
            if light {
                inRing = true
            } else if inRing {
                return CGFloat(centre - (y + 1)) / scale
            }
        }
        return nil
    }

    @Test("A figure made at a phone's graph names a small scope's documents clear of their rings (#2265)",
          .enabled(if: seriesOffscreenHasMetal))
    func aFiguresLabelsKeepOffTheRings() async throws {
        let model = SeriesViewsModel()
        await model.prepare()
        try #require(model.maps != nil, "the bundled series maps did not load: \(model.unavailable ?? "no reason")")
        let renderer = try #require(model.graphRenderer)
        let rows = Self.threeApart(model)
        try #require(rows.count == 3, "found \(rows) apart")
        // A scope of the three alone, as the issue's tag on three documents: the graph draws each as a marker (L81).
        var flags = [UInt8](repeating: 1, count: model.graphPositions.count)
        for row in rows { flags[row] = 0 }
        model.update(colours: [], lens: .cluster, scope: flags)
        #expect(model.markedDocumentCount == 3)
        let manifest = ManifestStore()
        let scale = AnalyticsFigureExporter.scale
        for frame in Self.phoneFrames + Self.phoneFramesWithACard {
            // The phone's graph as its view reports it to the renderer: the drawable at three pixels a point. The plate
            // draws a marker the share of its height the screen's is of the graph's (`renderOffscreen`).
            let view = MTKView(frame: CGRect(origin: .zero, size: frame), device: renderer.device)
            #if os(iOS)
            view.contentScaleFactor = 3
            #endif
            renderer.mtkView(view, drawableSizeWillChange: CGSize(width: frame.width * 3, height: frame.height * 3))
            let plate = try #require(renderer.renderOffscreen(
                pixelSize: CGSize(width: Self.figurePlate.width * scale, height: Self.figurePlate.height * scale),
                supersample: 2))
            let image = try #require(Self.rgba(plate))
            let labels = SeriesGraphLabels.labels(model: model, size: Self.figurePlate, volumeLabel: { volumeID in
                manifest.entry(forVolumeId: volumeID).map(SeriesGraphLabels.volumeLabelParts(for:))
            })
            let ranks = SeriesGraphLabels.ranks(labels)
            #expect(ranks == [1, 2, 3], "at \(frame) the figure names \(ranks)")
            let anchors = labels.flatMap(\.anchors)
            for anchor in anchors {
                let radius = try #require(Self.ringRadius(image, at: anchor, scale: scale),
                                          "at \(frame) no ring is drawn around \(anchor)")
                for label in labels {
                    // The label's box keeps out of every ring: its nearest point is at least the ring's radius away.
                    let dx = max(label.frame.minX - anchor.x, 0, anchor.x - label.frame.maxX)
                    let dy = max(label.frame.minY - anchor.y, 0, anchor.y - label.frame.maxY)
                    let gap = (dx * dx + dy * dy).squareRoot()
                    print("[SeriesViewsPhoneTests] at \(frame) the ring around \(anchor) reaches \(radius) pt, "
                          + "and the label \(label.frame) lies \(gap) pt from it")
                    #expect(gap >= radius,
                            "at \(frame) the label \(label.frame) lies \(gap) pt from a ring reaching \(radius) pt")
                }
            }
        }
    }
}

// MARK: - SeriesMapChoiceTests (row L147, #2272)

/// The map a reader chose from a document's *On the Map* menu, and what a map window does with it (row L147, #2272):
/// `SeriesMapChoice.take(in:arriving:)`, by which `SemanticMapSpikeView.takeChosenMap(arriving:)` turns the
/// window and reveals the document again. The window itself is `ResearchRailMapsTests`' to watch on an iPhone and an
/// iPad, and the Mac's is walked in the check copy, where the same choice again matters most: it has one window. And
/// the map's loader, which a window opened on Timeline asks twice at once (`everyCallerWaitsForTheMap`).
@Suite("Series views — the map chosen from a document's rail (L147)")
@MainActor
struct SeriesMapChoiceTests {

    /// A document's request, as the rail's menu opens Series Maps with it.
    private static func request(_ key: String?) -> SemanticMapRequest {
        SemanticMapRequest(volumeIDs: nil, scopeLabel: nil, lensRawValue: SemanticMapLens.cluster.rawValue,
                           focusDocumentKey: key)
    }

    /// The document the reader chose a map for.
    private let document = Self.request("frus1961-63v06/d1")
    /// Another document, whose request another window shows.
    private let other = Self.request("frus1961-63v06/d2")

    /// A window open on the request hears a choice only when it changes, so the same map chosen twice must differ.
    @Test("The same map chosen twice from the same document is two choices")
    func eachChoiceIsNew() {
        let first = SeriesMapChoice(request: document, map: .chronology)
        let second = SeriesMapChoice(request: document, map: .chronology)
        #expect(first != second, "a second choice equal to the first never reaches the window open on it")
        #expect(first.request == second.request && first.map == second.map)
    }

    @Test("A choice that names another request is left for its own window")
    func anotherWindowsChoice() {
        let choice = SeriesMapChoice(request: document, map: .crossReferences)
        #expect(choice.take(in: other, arriving: false) == nil)
        #expect(choice.take(in: other, arriving: true) == nil)
        #expect(choice.take(in: nil, arriving: true) == nil)
    }

    /// A window handed the request applies it, the reveal among it, so the choice only turns it.
    @Test("A window handed the request turns to the map, and its own apply reveals the document")
    func aWindowHandedTheRequest() {
        let choice = SeriesMapChoice(request: document, map: .chronology)
        #expect(choice.take(in: document, arriving: true) == .turn)
    }

    /// The same map chosen again for a window open on the request: nothing new arrives to apply, so the choice reveals
    /// and holds the document again. Whether the window has applied the request doesn't count: the Mac's one window
    /// never records it applied, and there the same map chosen again only turned the window, leaving the day the reader
    /// had moved to on the Timeline (L147's walk of the check copy).
    @Test("A window open already on the request turns, and reveals the document again")
    func aWindowOpenOnTheRequest() {
        let choice = SeriesMapChoice(request: document, map: .chronology)
        #expect(choice.take(in: document, arriving: false) == .turnAndRevealAgain)
    }

    @Test("A request that names no document turns the window and has nothing to reveal again")
    func noDocument() {
        let whole = Self.request(nil)
        #expect(SeriesMapChoice(request: whole, map: .map).take(in: whole, arriving: false) == .turn)
    }

    /// A window opened on Timeline or Cross-References loads the map and the series maps at once, and the series maps'
    /// load asks for the map's index: so the map's loader is asked again while its first load is under way. Every
    /// caller must wait for that load (`BundledSemanticMap.prepare()`). Measured before they waited, in the rail's UI
    /// tests on an iPhone and an iPad: a window opened on Timeline said it was loading the series maps and never drew
    /// them. The load runs again keeping what was loaded (`reloadForTesting()`), since other suites read the map
    /// meanwhile.
    @Test("A caller that asks for the map while it loads waits for the load, as a window opened on Timeline does")
    func everyCallerWaitsForTheMap() async throws {
        // The map first, and the vectors with it, so that the load below reads the map at once.
        await BundledSemanticMap.prepare()
        try #require(BundledSemanticMap.index != nil, "the bundled map did not load")
        await BundledSemanticMap.reloadForTesting()
        let before = BundledSemanticMap.loadsFinishedForTesting
        // All four are queued on the main actor before this test first waits, so the last three ask while the first
        // one's load is under way.
        let callers = (0..<4).map { _ in
            Task { @MainActor in
                await BundledSemanticMap.prepare()
                return BundledSemanticMap.loadsFinishedForTesting > before
            }
        }
        var waited: [Bool] = []
        for caller in callers { waited.append(await caller.value) }
        #expect(waited == [true, true, true, true],
                "a caller that asked while the map loaded returned before the load finished: \(waited)")
    }
}

#if os(iOS)
/// Each map's header, laid out as wide as an iPhone SE's window at every text size (R14).
///
/// Whole, it left the map no room at the largest sizes, and *Meaning*'s ✕ stood where no touch reached it. So from the size at
/// which Search's Meaning strip is one line the header is one too, and its words are kept to two lines however large they are.
@Suite("Series views — each map's header at the largest text sizes (R14)", .serialized)
@MainActor
struct SeriesMapsHeaderTests {

    /// The setting that holds whether *Meaning*'s introduction shows (`SeriesMapsHeader.showsAbout`).
    private static let showsAbout = "semanticAnalytics.showsAbout"

    /// How tall a map's header is, 375 points wide, over the settings `store`.
    private func height(_ kind: SeriesViewsModel.Kind, at size: DynamicTypeSize, over store: UserDefaults) -> CGFloat {
        UIHostingController(rootView: SeriesMapsHeader(kind: kind).environment(\.dynamicTypeSize, size)
            .defaultAppStorage(store))
            .sizeThatFits(in: CGSize(width: 375, height: CGFloat.greatestFiniteMagnitude)).height
    }

    @Test("A header is one line at the sizes at which the Meaning strip is, and whole at the size below them",
          arguments: [SeriesViewsModel.Kind.map, .chronology, .crossReferences])
    func aHeaderIsOneLineAtTheLargestSizes(kind: SeriesViewsModel.Kind) throws {
        // Settings of the test's own: it wrote the app's real ones until L181, which every suite of a run shares.
        let suite = "SeriesMapsHeaderTests-\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        store.set(true, forKey: Self.showsAbout)
        let onPhone = UIDevice.current.userInterfaceIdiom == .phone
        let lines = DynamicTypeSize.allCases.filter { SemanticModeStrip.drawsRow(at: $0, onPhone: onPhone) }
        for size in lines {
            let tall = height(kind, at: size, over: store)
            #expect(tall > 30 && tall < 100, "\(kind) at \(size) is \(tall) points tall, which isn't one line of a header")
        }
        let below = try #require(DynamicTypeSize.allCases.last { !lines.contains($0) })
        let whole = height(kind, at: below, over: store)
        #expect(whole > 115, "\(kind) at \(below) is \(whole) points tall, which isn't the whole header")
        // And it is this store that the header reads: with the setting off in it, *Meaning*'s is its warning alone.
        guard kind == .map else { return }
        store.set(false, forKey: Self.showsAbout)
        let folded = height(kind, at: below, over: store)
        #expect(folded < whole, "with its introduction off, the header is \(folded) points tall, and whole it is \(whole)")
    }
}

// MARK: - SeriesMapsRoomTests (row L189)

/// What a map keeps of its page, by the heights the app measured on 2026-12-28 on an iPhone SE, an iPhone 17 and an iPad, at
/// each of their text sizes (row L189, #2380). `SeriesMapsRoom` can't measure what it has folded, and tells its height from a
/// line of its text; this holds the answer to the heights themselves.
///
/// Version history:
///   1.0 — 2026-12-28 (row L189): initial implementation
///   1.1 — 2027-01-01 (row L217): the line that the menu of the kinds of source takes at an accessibility text size
@Suite("Series views — a third of the page for each map (L189)")
@MainActor
struct SeriesMapsRoomTests {

    /// A page as it was measured. Each list is in the order of the maps' menu: *Meaning*, *Timeline* and *Cross-References*; or
    /// it has the one map that was measured with a scope chosen, or a slice drawn.
    struct Page: CustomTestStringConvertible, Sendable {
        /// The device, and how it is held or how wide its window is.
        let device: String
        /// Whether it is an iPhone.
        let onPhone: Bool
        /// The page under the bar.
        let size: CGSize
        /// The text size.
        let text: DynamicTypeSize
        /// The height of a line of the controls' text.
        let line: CGFloat
        /// Each map's introduction, whole.
        let introductions: [CGFloat]
        /// Each introduction's one line, where the walk folded it.
        let folded: [CGFloat?]
        /// What stands under each map, whole: its own line and the controls.
        let under: [CGFloat]
        /// The one line that folds to, where the walk folded it.
        let underLine: CGFloat?
        /// What else stood under the map: a scope's line, or a slice's way back.
        var with: SeriesMapsRoom.Additions = []

        nonisolated var testDescription: String {
            "\(device), \(text)" + (with.contains(.scope) ? ", with a scope" : with.contains(.slice) ? ", with a slice" : "")
        }
    }

    /// Every page measured.
    nonisolated static let pages: [Page] = [
        Page(device: "iPhone SE, upright", onPhone: true, size: CGSize(width: 375, height: 577), text: .large, line: 16,
             introductions: [227, 91, 133], folded: [30, nil, nil],
             under: [243, 256, 243], underLine: nil),
        Page(device: "iPhone SE, upright", onPhone: true, size: CGSize(width: 375, height: 577), text: .xLarge, line: 19,
             introductions: [292, 120, 143], folded: [52, 39, 63],
             under: [270, 288, 270], underLine: nil),
        Page(device: "iPhone SE, upright", onPhone: true, size: CGSize(width: 375, height: 577), text: .xxLarge, line: 21,
             introductions: [344, 129, 180], folded: [56, 67, 67],
             under: [311, 331, 311], underLine: 35),
        Page(device: "iPhone SE, upright", onPhone: true, size: CGSize(width: 375, height: 577), text: .xxxLarge, line: 23,
             introductions: [405, 140, 225], folded: [60, 72, 72],
             under: [333, 377, 355], underLine: 37),
        Page(device: "iPhone SE, upright", onPhone: true, size: CGSize(width: 375, height: 577), text: .accessibility1, line: 27,
             introductions: [552, 193, 289], folded: [69, 83, 83],
             under: [372, 447, 397], underLine: 69),
        Page(device: "iPhone SE, upright", onPhone: true, size: CGSize(width: 375, height: 577), text: .accessibility3, line: 39,
             introductions: [1135, 403, 541], folded: [72, 94, 88],
             under: [590, 695, 590], underLine: 93),
        Page(device: "iPhone SE, upright", onPhone: true, size: CGSize(width: 375, height: 577), text: .accessibility5, line: 51,
             introductions: [2041, 640, 880], folded: [65, 85, 80],
             under: [960, 1248, 1056], underLine: 93),
        Page(device: "iPhone 17, upright", onPhone: true, size: CGSize(width: 402, height: 708), text: .large, line: 16,
             introductions: [227, 90, 111], folded: [nil, nil, nil],
             under: [197, 223, 210], underLine: nil),
        Page(device: "iPhone 17, upright", onPhone: true, size: CGSize(width: 402, height: 708), text: .xxxLarge, line: 23,
             introductions: [377, 140, 197], folded: [60, 72, 72],
             under: [333, 355, 333], underLine: nil),
        Page(device: "iPhone 17, upright", onPhone: true, size: CGSize(width: 402, height: 707), text: .accessibility1, line: 27,
             introductions: [520, 193, 257], folded: [69, 83, 83],
             under: [371, 421, 396], underLine: nil),
        Page(device: "iPhone 17, upright", onPhone: true, size: CGSize(width: 402, height: 708), text: .accessibility3, line: 39,
             introductions: [1004, 355, 493], folded: [78, 104, 97],
             under: [553, 658, 588], underLine: 93),
        Page(device: "iPhone 17, upright", onPhone: true, size: CGSize(width: 402, height: 708), text: .accessibility5, line: 51,
             introductions: [1929, 578, 880], folded: [72, 94, 87],
             under: [908, 1148, 1004], underLine: 102),
        Page(device: "iPhone 17, sideways", onPhone: true, size: CGSize(width: 750, height: 304), text: .large, line: 16,
             introductions: [148, 69, 90], folded: [30, nil, nil],
             under: [184, 197, 184], underLine: 30),
        Page(device: "iPhone 17, sideways", onPhone: true, size: CGSize(width: 750, height: 304), text: .xxxLarge, line: 23,
             introductions: [218, 112, 112], folded: [37, 43, 43],
             under: [249, 249, 249], underLine: nil),
        Page(device: "iPhone 17, sideways", onPhone: true, size: CGSize(width: 750, height: 304), text: .accessibility1, line: 27,
             introductions: [309, 127, 159], folded: [42, 49, 49],
             under: [277, 302, 302], underLine: nil),
        Page(device: "iPhone 17, sideways", onPhone: true, size: CGSize(width: 750, height: 304), text: .accessibility3, line: 39,
             introductions: [515, 169, 261], folded: [93, 64, 63],
             under: [448, 483, 448], underLine: 54),
        Page(device: "iPad Pro 13-inch, narrowest window", onPhone: false, size: CGSize(width: 375, height: 926), text: .large, line: 16,
             introductions: [227, 91, 133], folded: [nil, nil, nil],
             under: [243, 256, 243], underLine: nil),
        Page(device: "iPad Pro 13-inch, narrowest window", onPhone: false, size: CGSize(width: 375, height: 926), text: .xxxLarge, line: 23,
             introductions: [405, 140, 225], folded: [60, nil, nil],
             under: [333, 377, 355], underLine: nil),
        Page(device: "iPad Pro 13-inch, narrowest window", onPhone: false, size: CGSize(width: 375, height: 926), text: .accessibility1, line: 27,
             introductions: [552, 193, 289], folded: [69, 83, 83],
             under: [372, 447, 397], underLine: nil),
        Page(device: "iPad Pro 13-inch, narrowest window", onPhone: false, size: CGSize(width: 375, height: 926), text: .accessibility3, line: 39,
             introductions: [1135, 403, 541], folded: [72, 94, 88],
             under: [590, 695, 590], underLine: 93),
        Page(device: "iPad Pro 13-inch, narrowest window", onPhone: false, size: CGSize(width: 375, height: 926), text: .accessibility5, line: 51,
             introductions: [2041, 640, 880], folded: [65, 85, 80],
             under: [960, 1248, 1056], underLine: 93),
        Page(device: "iPad Pro 13-inch, whole", onPhone: false, size: CGSize(width: 1376, height: 921), text: .large, line: 16,
             introductions: [111, 70, 70], folded: [nil, nil, nil],
             under: [193, 193, 193], underLine: nil),
        Page(device: "iPad Pro 13-inch, whole", onPhone: false, size: CGSize(width: 1376, height: 921), text: .xxxLarge, line: 23,
             introductions: [139, 84, 112], folded: [nil, nil, nil],
             under: [229, 229, 229], underLine: nil),
        Page(device: "iPad Pro 13-inch, whole", onPhone: false, size: CGSize(width: 1376, height: 921), text: .accessibility1, line: 27,
             introductions: [218, 95, 127], folded: [42, 49, 49],
             under: [249, 274, 249], underLine: nil),
        Page(device: "iPad Pro 13-inch, whole", onPhone: false, size: CGSize(width: 1376, height: 921), text: .accessibility3, line: 39,
             introductions: [299, 123, 169], folded: [54, 64, 64],
             under: [316, 351, 316], underLine: nil),
        Page(device: "iPad Pro 13-inch, whole", onPhone: false, size: CGSize(width: 1376, height: 921), text: .accessibility5, line: 51,
             introductions: [554, 214, 274], folded: [67, 79, 79],
             under: [444, 540, 492], underLine: 67),
        Page(device: "iPhone 17, upright", onPhone: true, size: CGSize(width: 402, height: 708), text: .large, line: 16,
             introductions: [227], folded: [nil],
             under: [289], underLine: nil, with: .slice),
        Page(device: "iPhone 17, upright", onPhone: true, size: CGSize(width: 402, height: 708), text: .large, line: 16,
             introductions: [227], folded: [30],
             under: [279], underLine: nil, with: .scope),
        Page(device: "iPhone 17, upright", onPhone: true, size: CGSize(width: 402, height: 708), text: .large, line: 16,
             introductions: [111], folded: [nil],
             under: [318], underLine: nil, with: .scope),
        Page(device: "iPhone SE, upright", onPhone: true, size: CGSize(width: 375, height: 577), text: .large, line: 16,
             introductions: [227], folded: [30],
             under: [335], underLine: nil, with: .slice),
        Page(device: "iPhone SE, upright", onPhone: true, size: CGSize(width: 375, height: 577), text: .large, line: 16,
             introductions: [227], folded: [30],
             under: [293], underLine: nil, with: .scope),
        Page(device: "iPad Pro 13-inch, whole", onPhone: false, size: CGSize(width: 1376, height: 921), text: .large, line: 16,
             introductions: [111], folded: [nil],
             under: [217], underLine: nil, with: .scope),
        Page(device: "iPad Pro 13-inch, whole", onPhone: false, size: CGSize(width: 1376, height: 921), text: .large, line: 16,
             introductions: [70], folded: [nil],
             under: [217], underLine: nil, with: .scope),
    ]

    /// Whether the rule folds what stands under the maps on a page, and which introductions it folds.
    private func rule(on page: Page) -> (introductions: [Bool], controls: Bool) {
        (page.introductions.map {
            SeriesMapsRoom.foldsIntroduction(at: page.text, onPhone: page.onPhone, height: $0, in: page.size, line: page.line,
                                             with: page.with)
        }, SeriesMapsRoom.foldsControls(at: page.text, in: page.size, line: page.line, with: page.with))
    }

    @Test("Each map keeps a third of its page, and its introduction gives way before what stands under it", arguments: pages)
    func eachMapKeepsAThird(_ page: Page) {
        let folds = rule(on: page)
        for map in page.introductions.indices {
            #expect(folds.introductions[map] || !folds.controls, "Map \(map)'s introduction is whole, over controls of one line.")
            let over = folds.introductions[map]
                ? page.folded[map] ?? SeriesMapsRoom.introductionLine(line: page.line) : page.introductions[map]
            let under = folds.controls ? page.underLine ?? 2 * page.line : page.under[map]
            let share = (page.size.height - over - under) / page.size.height
            #expect(share >= SeriesMapsRoom.leastShare, "Map \(map) keeps \(share) of the page.")
        }
    }

    /// The controls are what a reader uses a map by, so they stay where the maps have room beside them: they fold only where,
    /// whole, they would leave one of the three less than about a third under an introduction of one line.
    @Test("The controls stay whole wherever the maps have room beside them", arguments: pages)
    func theControlsStayWhereThereIsRoom(_ page: Page) {
        guard rule(on: page).controls else { return }
        let least = page.introductions.indices.map { map in
            let over = page.folded[map] ?? SeriesMapsRoom.introductionLine(line: page.line)
            return (page.size.height - over - page.under[map]) / page.size.height
        }.min() ?? 0
        #expect(least < SeriesMapsRoom.leastShare + 0.03, "Whole, they would leave every map \(least) of the page.")
    }

    /// At an accessibility text size the menu that shows one kind of source alone has a line of its own under *Color by* (row L217), and no page
    /// above had it when it was measured. It's measured here. An iPhone 17 Pro Max's page is 82 points taller than an iPhone 17's, so at the first
    /// of those sizes its controls stay whole, and *Timeline*, which has the least, keeps 36 percent of it. With the menu it would keep 32.
    @Test("The menu of the kinds of source counts among the controls, which fold where it would take a map's third (L217)")
    func theMenuOfTheKindsTakesALine() {
        for (text, line) in [(DynamicTypeSize.accessibility1, 27.0), (.accessibility3, 39), (.accessibility5, 51)] as [(DynamicTypeSize, CGFloat)] {
            let menu = UIHostingController(rootView: SemanticMapKindMenu(lens: .provenance, kinds: SemanticMapLens.provenance.kinds, shown: nil) { _ in }
                .environment(\.dynamicTypeSize, text)).sizeThatFits(in: CGSize(width: 370, height: CGFloat.greatestFiniteMagnitude)).height
            #expect(menu >= line && menu <= 1.3 * line, "\(text): the menu is \(menu) points tall, and a line of the controls' text \(line)")
        }
        let proMax = CGSize(width: 440, height: 790), iPad = CGSize(width: 1_376, height: 921)
        #expect(!SeriesMapsRoom.foldsControls(at: .accessibility1, in: proMax, line: 27, with: []), "they fold with no menu to make room for")
        #expect(SeriesMapsRoom.foldsControls(at: .accessibility1, in: proMax, line: 27, with: .kinds), "the menu takes some of Timeline's third")
        #expect(!SeriesMapsRoom.foldsControls(at: .accessibility3, in: iPad, line: 39, with: .kinds), "they fold on an iPad, which has the room")
    }

    /// The first six are as the app drew them: three chips in a row on an iPhone 17 at the standard size, and two rows on an
    /// iPhone SE, whose page is 27 points narrower. Those with *Your Research* are worked out from the chips' widths.
    @Test("The scope and the menus beside it take the rows that the page gives them")
    func theScopesRows() {
        let iPhone: CGFloat = 402, small: CGFloat = 375, sideways: CGFloat = 750, iPad: CGFloat = 1_376
        #expect(SeriesMapsRoom.scopeRows(line: 16, with: [], width: iPhone) == 1)
        #expect(SeriesMapsRoom.scopeRows(line: 16, with: [], width: small) == 2)
        #expect(SeriesMapsRoom.scopeRows(line: 19, with: [], width: iPhone) == 2)
        #expect(SeriesMapsRoom.scopeRows(line: 16, with: .scope, width: iPhone) == 2)
        #expect(SeriesMapsRoom.scopeRows(line: 27, with: [], width: sideways) == 1)
        #expect(SeriesMapsRoom.scopeRows(line: 39, with: [], width: sideways) == 2)
        #expect(SeriesMapsRoom.scopeRows(line: 16, with: .sets, width: iPhone) == 2)
        #expect(SeriesMapsRoom.scopeRows(line: 19, with: .sets, width: iPhone) == 3)
        #expect(SeriesMapsRoom.scopeRows(line: 39, with: [.sets, .scope], width: iPad) == 1)
    }

    @Test("At the standard text size an iPhone 17 held upright and an iPad's whole window fold nothing")
    func nothingFoldsWhereThereIsRoom() {
        let roomy = Self.pages.filter {
            $0.text == .large && $0.with.isEmpty && ["iPhone 17, upright", "iPad Pro 13-inch, whole"].contains($0.device)
        }
        #expect(!roomy.isEmpty)
        for page in roomy {
            let folds = rule(on: page)
            #expect(!folds.controls && !folds.introductions.contains(true), "\(page.device): \(folds)")
        }
    }
}
#endif
