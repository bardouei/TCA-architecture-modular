import DomainCore
import Foundation
import Testing

struct RoomBoundaryTests {
    private func p(_ x: Double, _ y: Double) -> ScanPoint { .init(x: x, y: y) }

    private func rooms(rightEdgeStart: Double = 2) throws -> FloorScan {
        try #require(FloorScan(
            segments: [
                .init(kind: .wall, start: p(2, 0), end: p(2, 4)),
                .init(kind: .door, start: p(2, 2.7), end: p(2, 1.3))
            ],
            objects: [],
            floors: [
                [p(0, 0), p(2, 0), p(2, 4), p(0, 4)],
                [p(rightEdgeStart, 0), p(4, 0), p(4, 4), p(rightEdgeStart, 4)]
            ]
        ))
    }

    @Test func pathCrossesSharedFloorEdgeOnlyThroughSupportedDoorway() throws {
        let scan = try rooms()
        #expect(scan.allowsNavigationPoint(p(2, 2)))
        #expect(!scan.allowsNavigationPoint(p(2, 1)))
        let route = try #require(scan.routes(from: p(1, 1), to: [p(3, 1)])?.first)
        let crossing = try #require(route.first { $0.x == 2 })
        #expect((1.5...2.5).contains(crossing.y))
        #expect(route.last == p(3, 1))

        let gap = try rooms(rightEdgeStart: 2.4)
        #expect(!gap.allowsNavigationPoint(p(2, 2)))
        #expect(gap.routes(from: p(1, 1), to: [p(3, 1)]) == nil)
    }

    @Test func restrictedZonesMustBeInBoundsAndLeaveAPath() throws {
        let scan = try rooms()
        var plan = MapNavigation(
            home: .init(name: "Home", coordinate: p(1, 2), heading: 0),
            destinations: [.init(name: "Education", coordinate: p(3, 2))]
        )
        plan.restricted = [.init(corners: [p(0, 0), p(1, 0), p(1, 1), p(0, 1)])]
        #expect(plan.isValid(in: scan))
        for zone in [
            [p(0, 0), p(1, 0), p(1, 1)],
            [p(-1, 0), p(1, 0), p(1, 1), p(-1, 1)],
            [p(1.8, 1), p(2.2, 1), p(2.2, 3), p(1.8, 3)]
        ] {
            plan.restricted = [.init(corners: zone)]
            #expect(!plan.isValid(in: scan))
        }
    }
}
