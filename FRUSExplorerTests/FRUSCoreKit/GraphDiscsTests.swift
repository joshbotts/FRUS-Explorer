// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

/// The last step of the two cross-reference graphs' layouts (#2436, #2427; row L190): no two circles left lying on each other, none
/// under the center's name, and a touch that chooses the circle the reader sees. And the two label rules that row added.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation
@Suite("A graph's circles stand clear of one another (#2436)")
struct GraphDiscsTests {

    private let canvas = CGRect(x: 0, y: 0, width: 400, height: 360)

    /// How far two points stand from each other.
    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

    @Test("Circles at one point part, though nothing says which way, and part the same way every time")
    func coincidentCirclesPart() {
        // Twelve in one corner, as the layout's edges left them, where only the last could be seen.
        let corner = CGPoint(x: 48, y: 48), centers = [CGPoint(x: 200, y: 180)] + Array(repeating: corner, count: 12)
        let radii = [CGFloat(28)] + Array(repeating: 18, count: 12), bounds = canvas.insetBy(dx: 48, dy: 48)
        #expect(!GraphDiscs.areClear(centers, radii: radii, pinned: 0), "precondition")
        let parted = GraphDiscs.parted(centers, radii: radii, pinned: 0, within: bounds)
        #expect(GraphDiscs.areClear(parted, radii: radii, pinned: 0))
        #expect(parted[0] == centers[0], "the center moved")
        #expect(parted.dropFirst().allSatisfy { bounds.contains($0) || ($0.x <= bounds.maxX && $0.y <= bounds.maxY && $0.x >= 48 && $0.y >= 48) })
        #expect(parted == GraphDiscs.parted(centers, radii: radii, pinned: 0, within: bounds))
    }

    @Test("Circles that stand clear already aren't moved, and neither is one 2 points from another")
    func clearCirclesStay() {
        let centers = [CGPoint(x: 100, y: 100), CGPoint(x: 138, y: 100), CGPoint(x: 300, y: 200)], radii: [CGFloat] = [18, 18, 18]
        #expect(GraphDiscs.parted(centers, radii: radii, pinned: nil, within: canvas) == centers)
        // One point nearer, and the two share the push.
        let crowded = [CGPoint(x: 100, y: 100), CGPoint(x: 130, y: 100)]
        let parted = GraphDiscs.parted(crowded, radii: [18, 18], pinned: nil, within: canvas)
        #expect(distance(parted[0], parted[1]) >= 37.8)
        #expect(abs((parted[0].x + parted[1].x) / 2 - 115) < 0.5 && parted[0].x < 100 && parted[1].x > 130)
    }

    @Test("A row of circles pressed along the canvas's edge parts, and none leaves the canvas")
    func aRowAlongTheEdgeParts() {
        // Ten in 150 points of the top edge, where a push straight along it would leave them pressing on each other for good.
        let bounds = canvas.insetBy(dx: 48, dy: 48), centers = (0..<10).map { CGPoint(x: 100 + CGFloat($0) * 15, y: 48) }
        let radii = Array(repeating: CGFloat(18), count: 10)
        let parted = GraphDiscs.parted(centers, radii: radii, pinned: nil, within: bounds)
        #expect(GraphDiscs.areClear(parted, radii: radii, pinned: nil))
        #expect(parted.allSatisfy { $0.x >= bounds.minX && $0.x <= bounds.maxX && $0.y >= bounds.minY && $0.y <= bounds.maxY }, "\(parted)")
    }

    @Test("No circle stays under the plate behind the center's name")
    func noneUnderTheName() {
        let center = CGPoint(x: 200, y: 180), bounds = canvas.insetBy(dx: 48, dy: 48)
        let label = GraphLabelRequest(id: "c", center: center, radius: 28, size: CGSize(width: 120, height: 11))
        let plate = GraphNodeLabels.plateRect(behind: GraphNodeLabels.labelRect(for: label))
        // Wholly under it, across its end, and touching it from below.
        for under in [CGPoint(x: 200, y: plate.midY), CGPoint(x: plate.maxX - 4, y: plate.midY), CGPoint(x: 170, y: plate.maxY + 10),
                      CGPoint(x: plate.minX + 1, y: plate.midY)] {
            let centers = [center, under], radii: [CGFloat] = [28, 18]
            #expect(!GraphDiscs.areClear(centers, radii: radii, pinned: 0, plate: plate), "precondition: \(under)")
            let parted = GraphDiscs.parted(centers, radii: radii, pinned: 0, within: bounds, clearOf: plate)
            #expect(GraphDiscs.areClear(parted, radii: radii, pinned: 0, plate: plate), "\(under) ended at \(parted[1])")
            #expect(parted[0] == center)
        }
        // Where the canvas ends just below the name, a circle there goes to its side.
        let low = CGRect(x: 48, y: 48, width: 304, height: plate.maxY - 48 + 4)
        let parted = GraphDiscs.parted([center, CGPoint(x: 210, y: plate.midY)], radii: [28, 18], pinned: 0, within: low, clearOf: plate)
        #expect(GraphDiscs.areClear(parted, radii: [28, 18], pinned: 0, plate: plate), "\(parted)")
    }

    @Test("Where a canvas has no room for them all, it stops, and says that they aren't clear")
    func noRoom() {
        let radii = Array(repeating: CGFloat(18), count: 60), bounds = CGRect(x: 48, y: 48, width: 60, height: 40)
        let centers = (0..<60).map { CGPoint(x: 50 + CGFloat($0 % 6) * 8, y: 50 + CGFloat($0 / 6) * 3) }
        let parted = GraphDiscs.parted(centers, radii: radii, pinned: nil, within: bounds)
        #expect(parted.count == 60 && parted.allSatisfy { $0.x.isFinite && $0.y.isFinite })
        #expect(!GraphDiscs.areClear(parted, radii: radii, pinned: nil))
        #expect(GraphDiscs.parted([CGPoint(x: 5, y: 5)], radii: [18], pinned: nil, within: bounds) == [CGPoint(x: 5, y: 5)], "one circle has nothing to part from")
    }

    @Test("A touch on a circle chooses it, whatever stands beside it: a circle's reach never covers another's disc")
    func aTouchChoosesWhatIsSeen() {
        // Three side by side, 2 points apart, and one that stands alone. The last is drawn, and takes a touch, over the rest.
        let centers = [CGPoint(x: 100, y: 100), CGPoint(x: 138, y: 100), CGPoint(x: 170, y: 100), CGPoint(x: 300, y: 250)]
        let radii: [CGFloat] = [18, 18, 12, 18]
        let reach = GraphDiscs.touchRadii(centers, radii: radii, reach: 24)
        #expect(reach == [20, 20, 14, 24], "\(reach)")
        var touches = 0
        for (index, center) in centers.enumerated() {
            for step in 0..<16 {
                let angle = CGFloat(step) * .pi / 8
                let touch = CGPoint(x: center.x + (radii[index] - 0.5) * cos(angle), y: center.y + (radii[index] - 0.5) * sin(angle))
                let taken = centers.indices.last { distance(centers[$0], touch) <= reach[$0] }
                #expect(taken == index, "a touch on circle \(index) at \(touch) chose \(taken.map(String.init) ?? "none")")
                touches += 1
            }
        }
        #expect(touches == 64)
        // Circles that do lie on each other keep the whole of their own.
        #expect(GraphDiscs.touchRadii([.zero, CGPoint(x: 5, y: 0)], radii: [18, 18], reach: 24) == [18, 18])
    }

    // MARK: The timeline's step

    @Test("On a timeline a circle that stands on another goes up or down at its own date, and what stands free stays")
    func circlesStackAtTheirDates() {
        // The center with its name under it, a circle in the lane behind the name, one in the lane below that, one that stands
        // free, and two at nearly one place.
        let center = CGPoint(x: 200, y: 180), heights = CGFloat(26)...334
        let plate = GraphNodeLabels.plateRect(behind: GraphNodeLabels.labelRect(for: GraphLabelRequest(
            id: "c", center: center, radius: 24, size: CGSize(width: 60, height: 22))))
        let centers = [center, CGPoint(x: 206, y: 238), CGPoint(x: 212, y: 296), CGPoint(x: 300, y: 180), CGPoint(x: 60, y: 122),
                       CGPoint(x: 66, y: 122)]
        let radii: [CGFloat] = [24, 20, 24, 14, 18, 18]
        #expect(!GraphDiscs.areClear(centers, radii: radii, pinned: 0, plate: plate), "precondition")
        let (stacked, isClear) = GraphDiscs.stacked(centers, radii: radii, pinned: 0, between: heights, clearOf: plate)
        #expect(isClear && GraphDiscs.areClear(stacked, radii: radii, pinned: 0, plate: plate), "\(stacked)")
        #expect(stacked.map(\.x) == centers.map(\.x), "a circle left its date")
        #expect(stacked[0] == center && stacked[3] == centers[3] && stacked[4] == centers[4], "one that stood free moved: \(stacked)")
        // The first stands right under the name, and the one below it gives way by what it must.
        #expect(abs(stacked[1].y - (plate.maxY + 22)) < 0.01, "\(stacked[1])")
        #expect(stacked[2].y > 296 && stacked[2].y < 300, "\(stacked[2])")
        #expect(abs(abs(stacked[5].y - 122) - (38 * 38 - 6 * 6).squareRoot()) < 0.01, "\(stacked[5])")
        // And it comes out the same again, and stays as it is.
        #expect(GraphDiscs.stacked(centers, radii: radii, pinned: 0, between: heights, clearOf: plate).centers == stacked)
        #expect(GraphDiscs.stacked(stacked, radii: radii, pinned: 0, between: heights, clearOf: plate).centers == stacked)
    }

    @Test("An opened group's documents gather about the middle, and move nothing that stood there")
    func aCrowdGathersAboutTheMiddle() {
        // Sixty documents over 90 points of dates, beside the center, with a circle of the graph's own in the lane above.
        let center = CGPoint(x: 200, y: 400), own = CGPoint(x: 300, y: 342)
        let centers = [center, own] + (0..<60).map { CGPoint(x: 250 + CGFloat($0) * 1.5, y: $0.isMultiple(of: 2) ? 60 : 740) }
        let radii = [CGFloat(24), 20] + Array(repeating: 14, count: 60)
        let (stacked, isClear) = GraphDiscs.stacked(centers, radii: radii, pinned: 0, crowd: Set(2..<62), between: 26...774)
        #expect(isClear && GraphDiscs.areClear(stacked, radii: radii, pinned: 0))
        #expect(stacked.map(\.x) == centers.map(\.x))
        #expect(stacked[0] == center && stacked[1] == own, "the opened group moved another circle")
        // Twenty rows of 30 points, a little short of three to a row, and as many above the middle as below.
        let depths = stacked.dropFirst(2).map { $0.y - 400 }
        #expect(depths.allSatisfy { abs($0) < 310 }, "\(depths.max() ?? 0), \(depths.min() ?? 0)")
        #expect(abs(depths.count { $0 < 0 } - depths.count { $0 > 0 }) < 8)
    }

    @Test("Where a date has no height left it says so, no circle leaves its date for it, and a higher canvas has room for all")
    func aDateWithNoRoom() {
        // An iPhone SE's canvas with the sheet at half height, 145 points to an axis at 111: the center, and four groups within 28
        // points of dates. The lanes had two past its top and two on its axis.
        let center = CGPoint(x: 90, y: 64.5)
        let plate = GraphNodeLabels.plateRect(behind: GraphNodeLabels.labelRect(for: GraphLabelRequest(
            id: "c", center: center, radius: 24, size: CGSize(width: 60, height: 22))))
        let centers = [center, CGPoint(x: 80, y: 6.5), CGPoint(x: 96, y: 122.5), CGPoint(x: 104, y: 6.5), CGPoint(x: 108, y: 122.5)]
        let radii = Array(repeating: CGFloat(24), count: 5)
        let low = GraphDiscs.stacked(centers, radii: radii, pinned: 0, between: 26...83, clearOf: plate)
        #expect(!low.isClear && !GraphDiscs.areClear(low.centers, radii: radii, pinned: 0, plate: plate))
        #expect(low.centers.map(\.x) == centers.map(\.x) && low.centers.map(\.y) == [64.5, 26, 83, 26, 83], "\(low.centers)")
        // An opened group's documents with no height left stand in their lanes too, and not all on the middle.
        #expect(GraphDiscs.stacked(centers, radii: radii, pinned: 0, crowd: [1, 2, 3, 4], between: 26...83, clearOf: plate) == low)
        let high = GraphDiscs.stacked(centers, radii: radii, pinned: 0, between: 26...300, clearOf: plate)
        #expect(high.isClear && GraphDiscs.areClear(high.centers, radii: radii, pinned: 0, plate: plate), "\(high.centers)")
        #expect(high.centers.map(\.x) == centers.map(\.x))
        // One circle has nothing to stand on.
        #expect(GraphDiscs.stacked([center], radii: [24], pinned: nil, between: 26...83) == ([center], true))
    }

    // MARK: The labels

    @Test("A label at the foot of the canvas goes above its circle, and one with room at neither place isn't drawn")
    func labelsStayInsideTheCanvas() {
        func request(_ id: String, x: CGFloat, y: CGFloat, height: CGFloat = 30) -> GraphLabelRequest<String> {
            GraphLabelRequest(id: id, center: CGPoint(x: x, y: y), radius: 18, size: CGSize(width: 40, height: height))
        }
        let requests = [request("center", x: 200, y: 180), request("foot", x: 100, y: 328), request("head", x: 300, y: 32), request("tall", x: 60, y: 180, height: 200)]
        let placed = GraphNodeLabels.place(requests, within: canvas)
        #expect(placed["foot"] == GraphNodeLabels.labelRectAbove(for: requests[1]), "it ran off the canvas's foot")
        #expect(placed["head"] == GraphNodeLabels.labelRect(for: requests[2]))
        #expect(placed["tall"] == nil)
        #expect(placed.values.allSatisfy { canvas.contains($0) })
        // With no canvas given, each stands where it falls, as before.
        #expect(GraphNodeLabels.place(requests)["foot"] == GraphNodeLabels.labelRect(for: requests[1]))
    }

    @Test("A volume's name takes one line, or two where it's long, and its years a line of their own over a group")
    func volumeNameLines() {
        #expect(GraphNodeLabels.volumeNameLines("FRUS, 1943, vol. I") == ["1943, vol. I"])
        #expect(GraphNodeLabels.volumeNameLines("FRUS, 1943, vol. I", yearsApart: true) == ["1943", "vol. I"])
        #expect(GraphNodeLabels.volumeNameLines("FRUS, 1969–1976, vol. XXXVIII, pt. 1") == ["1969–1976, vol. XXXVIII, pt. 1"])
        #expect(GraphNodeLabels.volumeNameLines("FRUS, 1969–1976, vol. XXXVIII, pt. 1", yearsApart: true) == ["1969–1976", "vol. XXXVIII, pt. 1"])
        #expect(GraphNodeLabels.volumeNameLines("FRUS, The Paris Peace Conference, 1919, vol. VIII", yearsApart: true)
                == ["The Paris Peace Conference,", "1919, vol. VIII"])
        // A name that's years alone, and one whose rest is too long for a line.
        #expect(GraphNodeLabels.volumeNameLines("FRUS, 1870", yearsApart: true) == ["1870"])
        #expect(GraphNodeLabels.volumeNameLines("FRUS, 1945–1950, Emergence of the Intelligence Establishment", yearsApart: true)
                == ["1945–1950, Emergence of the", "Intelligence Establishment"])
    }
}
