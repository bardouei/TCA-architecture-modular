import Foundation

public struct MapNavigation: Codable, Equatable, Sendable {
    public struct Destination: Codable, Equatable, Sendable {
        public var name: String
        public let x: Double
        public let y: Double
        public var coordinate: ScanPoint { .init(x: x, y: y) }

        public init(name: String, coordinate: ScanPoint) {
            self.name = name
            x = coordinate.x
            y = coordinate.y
        }
    }

    public struct Home: Codable, Equatable, Sendable {
        public var name: String
        public let x: Double
        public let y: Double
        public var heading: Double
        public var coordinate: ScanPoint { .init(x: x, y: y) }

        public init(name: String, coordinate: ScanPoint, heading: Double) {
            self.name = name
            x = coordinate.x
            y = coordinate.y
            self.heading = heading
        }
    }

    public var restricted: [FloorScan.Footprint]?
    public var clearance: Double?
    public var home: Home
    public var destinations: [Destination]

    public init(home: Home, destinations: [Destination]) {
        self.home = home
        self.destinations = destinations
    }

    public func isValid(in scan: FloorScan) -> Bool {
        let names = ([home.name] + destinations.map(\.name)).map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).precomposedStringWithCompatibilityMapping
        }
        return (1...40).contains(destinations.count)
            && (-180...180).contains(home.heading)
            && names.allSatisfy { (1...80).contains($0.utf16.count) }
            && Set(names.map { $0.lowercased(with: Locale(identifier: "fa")) }).count == names.count
            && (restricted?.count ?? 0) <= 32
            && restricted?.allSatisfy({ zone in
                zone.corners.count == 4 && zone.corners.allSatisfy { p in
                    p.x >= scan.bounds.min.x && p.x <= scan.bounds.max.x && p.y >= scan.bounds.min.y && p.y <= scan.bounds.max.y
                }
            }) != false
            && scan.routes(from: home.coordinate, to: destinations.map(\.coordinate),
                           radius: clearance ?? 0.20, restricted: restricted ?? []) != nil
    }
}

private struct Clearance {
    let scan: FloorScan
    let lines: [(ScanPoint, ScanPoint)]
    let restricted: [FloorScan.Footprint]
    init(_ scan: FloorScan, restricted: [FloorScan.Footprint] = []) {
        self.restricted = restricted
        self.scan = scan
        let passages = scan.segments.filter { $0.kind == .door || $0.kind == .opening }
        var edges: [(ScanPoint, ScanPoint)] = []
        for line in scan.segments where line.kind == .wall || line.kind == .window {
            let a = line.start, b = line.end
            let d = hypot(b.x-a.x, b.y-a.y)
            guard d > 0 else { continue }
            let ux = (b.x-a.x)/d, uy = (b.y-a.y)/d
            func offset(_ p: ScanPoint) -> Double { (p.x-a.x)*ux + (p.y-a.y)*uy }
            func aligned(_ p: ScanPoint) -> Bool { abs((p.y-a.y)*ux - (p.x-a.x)*uy) <= 0.06 }
            func point(_ t: Double) -> ScanPoint { .init(x: a.x+t*ux, y: a.y+t*uy) }
            var gaps: [(Double, Double)] = []
            if line.kind == .wall {
                for door in passages where aligned(door.start) && aligned(door.end) {
                    let x = offset(door.start), y = offset(door.end)
                    gaps.append((min(x,y), max(x,y)))
                }
            }
            var cursor = 0.0
            for (lo,hi) in gaps.sorted(by: { $0.0 < $1.0 }) where hi > cursor && lo < d {
                if lo > cursor { edges.append((point(cursor), point(lo))) }
                cursor = hi
            }
            if cursor < d { edges.append((point(cursor), b)) }
        }
        lines = edges
    }

    func usable(_ p: ScanPoint, radius: Double) -> Bool {
        let b = scan.measuredBounds
        guard p.x >= b.min.x, p.x <= b.max.x, p.y >= b.min.y, p.y <= b.max.y else { return false }
        func close(_ a: ScanPoint, _ b: ScanPoint) -> Bool {
            let x = b.x-a.x, y = b.y-a.y
            let t = min(1, max(0, ((p.x-a.x)*x+(p.y-a.y)*y)/max(1e-12, x*x+y*y)))
            let dx = p.x-a.x-t*x, dy = p.y-a.y-t*y
            return dx*dx+dy*dy <= radius*radius
        }
        func inside(_ poly: [ScanPoint], obstacle: Bool) -> Bool {
            var hit = false
            for i in poly.indices {
                let a = poly[i], b = poly[(i+1)%poly.count]
                if close(a,b) { return obstacle }
                if (a.y > p.y) != (b.y > p.y), p.x < a.x+(b.x-a.x)*(p.y-a.y)/(b.y-a.y) { hit.toggle() }
            }
            return hit
        }
        if let floors = scan.floors, !floors.contains(where: { inside($0, obstacle: false) }) {
            // Adjacent RoomPlan floor polygons share a seam. Permit crossing
            // only at a measured passage with floor support around the body.
            guard floors.count > 1, scan.segments.contains(where: {
                ($0.kind == .door || $0.kind == .opening) && close($0.start,$0.end)
            }) else { return false }
            for i in 0..<16 {
                let angle = Double(i)*Double.pi/8
                let q = ScanPoint(x:p.x+radius*cos(angle),y:p.y+radius*sin(angle))
                guard floors.contains(where: { polygon in
                    var hit = false
                    for k in polygon.indices {
                        let a = polygon[k], b = polygon[(k+1)%polygon.count]
                        if (a.y>q.y) != (b.y>q.y), q.x<a.x+(b.x-a.x)*(q.y-a.y)/(b.y-a.y) { hit.toggle() }
                    }
                    return hit
                }) else { return false }
            }
        }
        if restricted.contains(where: { inside($0.corners, obstacle: true) }) { return false }
        return !lines.contains(where: { close($0.0, $0.1) }) && !scan.objects.contains(where: { inside($0.corners, obstacle: true) })
    }
}

public extension FloorScan {
    func allowsNavigationPoint(_ point: ScanPoint) -> Bool {
        Clearance(self).usable(point, radius: 0.20)
    }

    /// Static preview only. Unknown or over-budget plans require field review.
    func routes(from home: ScanPoint, to targets: [ScanPoint], radius: Double = 0.20, restricted: [Footprint] = []) -> [[ScanPoint]]? {
        let b = measuredBounds, step = 0.10
        guard (0.20...2).contains(radius), (0...1000).contains(b.width), (0...1000).contains(b.height) else { return nil }
        let width = Int(b.width/step)+1, height = Int(b.height/step)+1, count = width*height
        let cost = segments.count + 4*(objects.count+restricted.count) + (floors ?? []).reduce(0) { $0 + $1.count }
        guard count <= 500_000, count*cost <= 32_000_000 else { return nil }
        let space = Clearance(self, restricted: restricted)
        guard ([home]+targets).allSatisfy({ space.usable($0, radius: radius) }) else { return nil }
        func point(_ i: Int) -> ScanPoint {
            .init(x: b.min.x+Double(i%width)*step, y: b.min.y+Double(i/width)*step)
        }
        func index(_ p: ScanPoint) -> Int {
            let x = min(width-1, Int(((p.x-b.min.x)/step).rounded()))
            let y = min(height-1, Int(((p.y-b.min.y)/step).rounded()))
            return x+y*width
        }
        let start = index(home)
        let margin = hypot(radius, step/2)
        guard space.usable(point(start), radius: margin) else { return nil }
        var parents = [Int](repeating: -1, count: count)
        var queue = [start], cursor = 0
        parents[start] = start
        var remaining = Set(targets.map(index))
        while cursor < queue.count && !remaining.isEmpty {
            let i = queue[cursor]
            cursor += 1
            remaining.remove(i)
            for j in [i-width, i+width, i-1, i+1] where j >= 0 && j < count && parents[j] == -1 {
                guard abs(i%width-j%width) + abs(i/width-j/width) == 1 else { continue }
                guard space.usable(point(j), radius: margin) else { parents[j] = -2; continue }
                parents[j] = i
                queue.append(j)
            }
        }
        guard remaining.isEmpty else { return nil }
        return targets.map { target in
            var path = [target], i = index(target)
            while i != start { path.append(point(i)); i = parents[i] }
            return ([home, point(start)] + path.reversed())
        }
    }
}
