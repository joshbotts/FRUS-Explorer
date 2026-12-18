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
import simd

/// Draws the series' chronology as one bitmap a decade (#2119, row L76), as
/// `tools/series-maps/maps_chronology.py` draws the website's image: a pixel a day, a column's
/// height the day's documents on the square-root scale against the series' busiest day
/// (`SeriesChronology.barFraction(documents:peak:)`), its colours the lens's slots stacked from the
/// bottom, the decade's densest month shaded behind the bars and a faint line at each new year.
///
/// **A scope is drawn over the whole series, never instead of it**, as the semantic map draws one:
/// the series' own columns stand as grey ground at the same scale, and the scope's documents are
/// stacked over them in the lens's colours, so a day's scoped column is never taller than the
/// series' and a scope reads as the part of the series it is.
///
/// A bitmap rather than a `Canvas`: 14 decades of 3,653 columns, stacked in up to 16 colours, is
/// 51,142 columns of work that changes only with the scope and the lens, so it is drawn once off the
/// main actor and shown as an image, which the figure export then draws as it is.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-17 (row L137, #2245): the strips say whether they were drawn under a scope (``Strips/isScoped``),
///          which a row's line reads
enum SeriesChronologyRaster {

    /// The ground the strips are drawn on: the semantic map's clear colour
    /// (`SemanticMapRenderer.backgroundClearColor`), so the three views share one ground.
    static let ground = SIMD3<Float>(0.06, 0.07, 0.09)
    /// A strip's width in pixels: the longest decade's days, one pixel each.
    static let stripWidth = 3_653
    /// A strip's height in pixels: two pixels a point at the height the view draws a strip.
    static let stripHeight = 96

    /// The strips, one a decade, oldest first. `CGImage` is immutable once made, which is what
    /// makes handing the strips across from the task that drew them safe.
    struct Strips: @unchecked Sendable {
        /// One image a decade, in the chronology's row order.
        let images: [CGImage]
        /// Whether they were drawn under a scope, the whole series in gray beneath the scope's documents, so that a
        /// decade the scope doesn't reach still shows the series' columns (row L137, #2245).
        var isScoped = false
    }

    /// The lens's colours as the bars draw them: opaque, each composited over the ground at its own
    /// alpha, with a floor, so the dimmest slot (the regions lens's ground between regions) still
    /// draws a bar, as the tool lifts it.
    /// - Parameter palette: The lens's palette (`SemanticMapColouring.palette(for:)`).
    /// - Returns: Sixteen opaque colours.
    static func opaqueColours(_ palette: [SIMD4<Float>]) -> [SIMD3<Float>] {
        (0..<SeriesChronology.slots).map { slot in
            guard slot < palette.count else { return SIMD3<Float>(0.8, 0.8, 0.8) }
            let colour = palette[slot]
            let alpha = max(colour.w, 0.55)
            return ground * (1 - alpha) + SIMD3(colour.x, colour.y, colour.z) * alpha
        }
    }

    /// Draws every decade's strip.
    /// - Parameters:
    ///   - whole: The whole series' chronology, which sets the scale and, under a scope, is the
    ///     ground.
    ///   - scoped: The chronology under the scope, or `nil` with none.
    ///   - palette: The lens's palette.
    /// - Returns: The strips, one a decade of `whole`.
    static func strips(whole: SeriesChronology, scoped: SeriesChronology?,
                       palette: [SIMD4<Float>]) -> Strips {
        let colours = opaqueColours(palette)
        let images = whole.rows.indices.compactMap { index -> CGImage? in
            strip(whole: whole.rows[index],
                  scoped: scoped.flatMap { index < $0.rows.count ? $0.rows[index] : nil },
                  peak: whole.peakDayDocuments, colours: colours)
        }
        return Strips(images: images, isScoped: scoped != nil)
    }

    /// Draws one decade.
    /// - Parameters:
    ///   - whole: The decade in the whole series.
    ///   - scoped: The decade under the scope, or `nil` with none.
    ///   - peak: The series' busiest day, the scale's top.
    ///   - colours: The lens's opaque colours.
    /// - Returns: The strip, or `nil` when the bitmap cannot be made.
    static func strip(whole: SeriesChronology.DecadeRow, scoped: SeriesChronology.DecadeRow?,
                      peak: Int, colours: [SIMD3<Float>]) -> CGImage? {
        let width = stripWidth, height = stripHeight
        var pixels = [UInt32](repeating: pack(ground), count: width * height)
        func column(_ x: Int, from top: Int, to bottom: Int, _ colour: UInt32) {
            guard x >= 0, x < width else { return }
            for y in max(0, top)..<min(height, bottom) { pixels[y * width + x] = colour }
        }

        // The decade's densest month, shaded behind the bars: the scope's, under a scope.
        let shown = scoped ?? whole
        if let month = shown.densestMonth {
            let start = Int(SeriesMapArtifacts.day(year: month.year, month: month.month, day: 1) - whole.firstDay)
            let next = month.month == 12
                ? SeriesMapArtifacts.day(year: month.year + 1, month: 1, day: 1)
                : SeriesMapArtifacts.day(year: month.year, month: month.month + 1, day: 1)
            let band = pack(ground + 0.045)
            for x in start..<Int(next - whole.firstDay) { column(x, from: 0, to: height, band) }
        }
        // A faint line at each new year.
        let yearLine = pack(ground + 0.022)
        for year in (whole.decade + 1)..<(whole.decade + 10) {
            column(Int(SeriesMapArtifacts.day(year: year, month: 1, day: 1) - whole.firstDay),
                   from: 0, to: height - 1, yearLine)
        }

        let ghost = pack(SIMD3<Float>(repeating: 0.24))
        let packed = colours.map(pack)
        for day in 0..<whole.dayCount {
            let total = whole.documents(onDay: day)
            guard total > 0 else { continue }
            let barHeight = Int((SeriesChronology.barFraction(documents: total, peak: peak)
                                 * Double(height - 1)).rounded())
            guard let scoped else {
                stack(whole, day: day, total: total, height: barHeight, x: day, colours: packed,
                      into: &pixels, width: width, stripHeight: height)
                continue
            }
            // Under a scope the series' column is ground, and the scope's stands on it.
            column(day, from: height - 1 - barHeight, to: height - 1, ghost)
            let inScope = scoped.documents(onDay: day)
            guard inScope > 0 else { continue }
            let scopedHeight = Int((SeriesChronology.barFraction(documents: inScope, peak: peak)
                                    * Double(height - 1)).rounded())
            stack(scoped, day: day, total: inScope, height: max(1, scopedHeight), x: day, colours: packed,
                  into: &pixels, width: width, stripHeight: height)
        }
        // The baseline, as long as the decade.
        let base = pack(ground + 0.10)
        for x in 0..<whole.dayCount { pixels[(height - 1) * width + x] = base }

        return image(pixels, width: width, height: height)
    }

    /// Stacks one day's documents by slot, the first slot at the bottom, each slot's share of the
    /// column in proportion to its documents.
    private static func stack(_ row: SeriesChronology.DecadeRow, day: Int, total: Int, height: Int, x: Int,
                              colours: [UInt32], into pixels: inout [UInt32], width: Int, stripHeight: Int) {
        let base = stripHeight - 1
        var below = 0
        var drawn = 0
        for slot in 0..<SeriesChronology.slots {
            let count = Int(row.counts[day * SeriesChronology.slots + slot])
            guard count > 0 else { continue }
            below += count
            let top = Int((Double(below) / Double(total) * Double(height)).rounded())
            if top > drawn {
                for y in (base - top)..<(base - drawn) where y >= 0 { pixels[y * width + x] = colours[slot] }
                drawn = top
            }
        }
    }

    /// A colour as one pixel: BGRA in memory, opaque, as a little-endian `UInt32`.
    private static func pack(_ colour: SIMD3<Float>) -> UInt32 {
        func byte(_ value: Float) -> UInt32 { UInt32((min(max(value, 0), 1) * 255).rounded()) }
        return 0xFF00_0000 | (byte(colour.x) << 16) | (byte(colour.y) << 8) | byte(colour.z)
    }

    /// Makes the image, tagged sRGB as the map's readback is (`SemanticMapRenderer.readbackColorSpace`).
    private static func image(_ pixels: [UInt32], width: Int, height: Int) -> CGImage? {
        let data = pixels.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                       bytesPerRow: width * 4,
                       space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue
                                                | CGBitmapInfo.byteOrder32Little.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
}
