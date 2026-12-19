import Foundation
import Testing
@testable import DomainCore

struct MapNavigationTests {
    @Test func navigationUsesScanMetresAndKeepsWaypointsClearOfObstacles() throws {
        let scan = try #require(FloorScan(
            segments: [
                .init(kind: .wall, start: .init(x: 0, y: 0), end: .init(x: 5, y: 0)),
                .init(kind: .wall, start: .init(x: 5, y: 0), end: .init(x: 5, y: 3)),
                .init(kind: .opening, start: .init(x: 3, y: 0), end: .init(x: 4, y: 0))
            ],
            objects: [.init(corners: [
                .init(x: 1.5, y: 1), .init(x: 2.5, y: 1), .init(x: 2.5, y: 2), .init(x: 1.5, y: 2)
            ])]
        ))
        #expect(scan.allowsNavigationPoint(.init(x: 3.5, y: 0)))
        #expect(!scan.allowsNavigationPoint(.init(x: 1, y: 0)))
        #expect(!scan.allowsNavigationPoint(.init(x: 2, y: 1.5)))
        #expect(!scan.allowsNavigationPoint(.init(x: 8, y: 1)))

        var plan = MapNavigation(
            home: .init(name: "Home", coordinate: .init(x: 1, y: 1), heading: 90),
            destinations: [.init(name: "Desk", coordinate: .init(x: 4, y: 2))]
        )
        #expect(plan.isValid(in: scan))
        let encoded = try JSONEncoder().encode(plan)
        let packet = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        let home = try #require(packet["home"] as? [String: Any])
        #expect(home["heading"] as? Double == 90)
        #expect(home["x"] as? Double == 1)
        plan.destinations[0].name = " HOME "
        #expect(!plan.isValid(in: scan))
    }
}

extension MapNavigationTests {
    @Test func closedRoomsAndNarrowDoorsAreNotReachable() throws {
        func p(_ x: Double, _ y: Double) -> ScanPoint { .init(x:x,y:y) }
        let floor = [p(0,0),p(6,0),p(6,4),p(0,4)]
        func room(_ gap: Double) throws -> FloorScan {
            var lines: [FloorScan.Segment] = [.init(kind: .wall, start: p(3,0), end: p(3,4))]
            if gap > 0 { lines.append(.init(kind: .door,start: p(3,2-gap/2),end: p(3,2+gap/2))) }
            return try #require(FloorScan(segments: lines, objects: [], floors: [floor]))
        }
        let scan = try room(0)
        #expect(!scan.allowsNavigationPoint(p(-0.15,2)))
        #expect(!scan.allowsNavigationPoint(p(2.9,2)))
        #expect(scan.routes(from: p(1,2), to: [p(2,2)]) != nil)
        #expect(scan.routes(from: p(1,2), to: [p(2,2),p(5,2)]) == nil)
        let tight = try room(0.35), open = try room(1)
        #expect(tight.routes(from: p(1,2), to: [p(5,2)]) == nil)
        #expect(open.routes(from: p(1,2), to: [p(5,2)]) != nil)
        #expect(open.routes(from: p(1,2), to: [p(5,2)], radius: 0.6) == nil)
    }
}
