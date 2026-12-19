import Foundation

public struct ScanPoint: Codable, Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct FloorScan: Codable, Equatable, Sendable {
    public struct Bounds: Codable, Equatable, Sendable {
        public let min: ScanPoint
        public let max: ScanPoint

        public var width: Double { max.x - min.x }
        public var height: Double { max.y - min.y }

        public init(min: ScanPoint, max: ScanPoint) {
            self.min = min
            self.max = max
        }
    }

    public struct Segment: Codable, Equatable, Sendable {
        public enum Kind: String, Codable, Sendable {
            case wall, door, opening, window
        }

        public let kind: Kind
        public let start: ScanPoint
        public let end: ScanPoint

        public init(kind: Kind, start: ScanPoint, end: ScanPoint) {
            self.kind = kind
            self.start = start
            self.end = end
        }
    }

    public struct Footprint: Codable, Equatable, Sendable {
        public let corners: [ScanPoint]

        public let identifier: UUID?
        public let category: String?
        public let height: Double?
        public init(corners: [ScanPoint], identifier: UUID? = nil, category: String? = nil, height: Double? = nil) {
            self.identifier = identifier
            self.category = category
            self.height = height
            self.corners = corners
        }
    }

    public let version: Int
    public let captureId: UUID
    public let bounds: Bounds
    public let segments: [Segment]
    public let objects: [Footprint]

    public let floors: [[ScanPoint]]?

    private static let robotMapMargin = 0.25

    public var measuredBounds: Bounds {
        let center = ScanPoint(x: (bounds.min.x + bounds.max.x) / 2, y: (bounds.min.y + bounds.max.y) / 2)
        let inset = Self.robotMapMargin
        return Bounds(
            min: ScanPoint(x: min(center.x, bounds.min.x + inset), y: min(center.y, bounds.min.y + inset)),
            max: ScanPoint(x: max(center.x, bounds.max.x - inset), y: max(center.y, bounds.max.y - inset))
        )
    }

    public init?(captureId: UUID = UUID(), segments: [Segment], objects: [Footprint], floors: [[ScanPoint]]? = nil) {
        self.floors = floors
        guard (floors?.count ?? 0) <= 32, floors?.allSatisfy({ (3...256).contains($0.count) }) != false else { return nil }
        let points = segments.flatMap { [$0.start, $0.end] } + objects.flatMap(\.corners) + (floors ?? []).flatMap { $0 }
        guard segments.contains(where: { $0.kind == .wall }),
              segments.count <= 1_000, objects.count <= 500,
              objects.allSatisfy({ $0.corners.count == 4 }),
              segments.allSatisfy({ hypot($0.end.x - $0.start.x, $0.end.y - $0.start.y) >= 0.01 }),
              points.allSatisfy({ (-499.5...499.5).contains($0.x) && (-499.5...499.5).contains($0.y) }),
              let minX = points.map(\.x).min(), let maxX = points.map(\.x).max(),
              let minY = points.map(\.y).min(), let maxY = points.map(\.y).max()
        else { return nil }

        self.version = 1
        self.captureId = captureId
        self.bounds = Bounds(
            min: ScanPoint(x: minX - Self.robotMapMargin, y: minY - Self.robotMapMargin),
            max: ScanPoint(x: maxX + Self.robotMapMargin, y: maxY + Self.robotMapMargin)
        )
        self.segments = segments
        self.objects = objects
    }
}

public struct ScanDestinations: Decodable, Equatable, Sendable {
    public struct Organization: Decodable, Equatable, Sendable {
        public let id: String
        public let name: String
    }

    public struct Floor: Decodable, Equatable, Identifiable, Sendable {
        public let id: String
        public let name: String
        public let location: String

        public var label: String {
            location.isEmpty ? name : "\(location) · \(name)"
        }
    }

    public let organization: Organization
    public let floors: [Floor]
    public let supportsRoomModels: Bool?
}
