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
