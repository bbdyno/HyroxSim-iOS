//
//  HyroxVenue.swift
//  HyroxCore
//
//  Created by bbdyno on 12/7/26.
//

import Foundation

/// A normalized 2D coordinate inside a HYROX venue (`0.0...1.0`, top-left origin).
public struct VenuePoint: Codable, Hashable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public func interpolated(to other: VenuePoint, t: Double) -> VenuePoint {
        let u = min(max(t, 0.0), 1.0)
        return VenuePoint(
            x: x + (other.x - x) * u,
            y: y + (other.y - y) * u
        )
    }

    public func distance(to other: VenuePoint) -> Double {
        hypot(other.x - x, other.y - y)
    }

    func clampedToArena() -> VenuePoint {
        VenuePoint(
            x: min(max(x, 0.0), 1.0),
            y: min(max(y, 0.0), 1.0)
        )
    }
}

/// A normalized 2D rectangle inside a HYROX venue (`0.0...1.0`, top-left origin).
public struct VenueRect: Codable, Hashable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var center: VenuePoint {
        VenuePoint(x: x + width * 0.5, y: y + height * 0.5)
    }

    public var minX: Double { x }
    public var maxX: Double { x + width }
    public var minY: Double { y }
    public var maxY: Double { y + height }

    public func contains(_ point: VenuePoint) -> Bool {
        point.x >= minX && point.x <= maxX && point.y >= minY && point.y <= maxY
    }
}

/// Geographical circuit region of a HYROX race venue.
public enum VenueRegion: String, Codable, CaseIterable, Hashable, Sendable {
    case koreaAsia = "KR · APAC"
    case oceaniaMiddleEast = "OCEANIA · MEA"
    case ukIreland = "UK · IRELAND"
    case dach = "DACH"
    case europe = "EUROPE"
    case americas = "AMERICAS"

    public init?(jsonKey: String) {
        if let exact = VenueRegion(rawValue: jsonKey) {
            self = exact
            return
        }
        switch jsonKey.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "koreaasia", "kr · apac", "kr-apac":
            self = .koreaAsia
        case "oceaniamiddleeast", "oceaniamea", "oceania · mea":
            self = .oceaniaMiddleEast
        case "ukireland", "uk · ireland":
            self = .ukIreland
        case "dach":
            self = .dach
        case "europe":
            self = .europe
        case "americas":
            self = .americas
        default:
            return nil
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let region = VenueRegion(jsonKey: raw) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unknown VenueRegion value: \(raw)"
            )
        }
        self = region
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

/// Architectural track/hall archetype of a HYROX venue.
public enum VenueArchetype: String, Codable, CaseIterable, Hashable, Sendable {
    /// 2–4 laps per 1 km run segment inside multi-bay convention halls (e.g., Incheon, Seoul, London Olympia).
    case multiLapConvention
    /// 1 continuous lap per 1 km run segment (e.g., London ExCeL).
    case singleLapMega
    /// World Championship central finish arena layout.
    case championshipGrid
    /// Elliptical dome stadium bowl and track (e.g., Singapore National Stadium).
    case ovalStadium
    /// Long narrow waterfront pier hall with hairpin end turns (e.g., Chicago Navy Pier, NYC Pier 76).
    case narrowPier
    /// Curved airport hangar with outdoor apron extension (e.g., Berlin Tempelhof).
    case curvedHangar
    /// Cruciform glass nave with north/south transept alcoves (e.g., Paris Grand Palais).
    case cruciformHall
    /// Circular rotunda dome connected to rectangular exhibition halls (e.g., Sydney Showground).
    case domeHybrid
}

/// Spatial motion style used to animate an athlete inside a station bay.
public enum StationMotionStyle: String, Codable, Hashable, Sendable {
    /// Stationary ergometer line with subtle rhythm pulse (SkiErg, Rowing).
    case ergRow
    /// Back-and-forth shuttle inside the bay (Sled Push, Sled Pull, Burpees, Lunges).
    case shuttleLane
    /// Rectangular perimeter carry loop inside/around the bay (Farmers Carry).
    case carryLoop
    /// Rig target area positioned adjacent to the Finish Arch (Wall Balls).
    case targetRig
}

/// Running direction around the perimeter track inside a HYROX venue.
public enum VenueTrackDirection: String, Codable, Hashable, Sendable {
    case counterClockwise
    case clockwise
}

/// Ancillary landmark zone category traced from official venue maps or compiled for estimated layouts.
public enum VenueAncillaryKind: String, Codable, Hashable, Sendable {
    case startTunnel
    case inArch
    case outArch
    case wallBallArch
    case finishArch
    case finishZone
    case ceremonyStage
    case viewingArea
    case bridgeCrossing
    case warmupZone
    case sponsorZone
}

/// A labeled polygonal ancillary zone inside a HYROX venue.
public struct VenueAncillaryZone: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let kind: VenueAncillaryKind
    public let label: String
    public let polygon: [VenuePoint]

    public init(id: String = UUID().uuidString, kind: VenueAncillaryKind, label: String, polygon: [VenuePoint]) {
        self.id = id
        self.kind = kind
        self.label = label
        self.polygon = polygon
    }
}

/// Landmark arches around a HYROX venue.
public enum VenueArchKind: String, Codable, Hashable, Sendable {
    case startTunnel
    case inArch
    case outArch
    case wallBallInArch
    case finishArch
}

/// Architectural hall partition or tribune landmark drawn on a venue blueprint.
public struct VenueZoneDivision: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let label: String
    public let rect: VenueRect

    public init(id: String, label: String, rect: VenueRect) {
        self.id = id
        self.label = label
        self.rect = rect
    }
}

/// Normalized geometry and motion configuration for one station bay inside a venue.
public struct StationBayLayout: Identifiable, Codable, Hashable, Sendable {
    public var id: String { stationNumber.description + "-" + (kind.dataKey ?? kind.displayName) }

    public let stationNumber: Int
    public let kind: StationKind
    public let rect: VenueRect
    public let polygon: [VenuePoint]
    public let headingDegrees: Double
    public let entryPoint: VenuePoint
    public let exitPoint: VenuePoint
    public let pathIn: [VenuePoint]
    public let pathOut: [VenuePoint]
    public let motionStyle: StationMotionStyle

    public init(
        stationNumber: Int,
        kind: StationKind,
        rect: VenueRect,
        entryPoint: VenuePoint,
        exitPoint: VenuePoint,
        motionStyle: StationMotionStyle,
        polygon: [VenuePoint] = [],
        headingDegrees: Double = -90,
        pathIn: [VenuePoint] = [],
        pathOut: [VenuePoint] = []
    ) {
        self.stationNumber = stationNumber
        self.kind = kind
        self.rect = rect
        self.polygon = polygon.isEmpty ? Self.rectCorners(rect) : polygon
        self.headingDegrees = headingDegrees
        self.entryPoint = entryPoint
        self.exitPoint = exitPoint
        self.pathIn = pathIn
        self.pathOut = pathOut
        self.motionStyle = motionStyle
    }

    private enum CodingKeys: String, CodingKey {
        case stationNumber, kind, rect, polygon, headingDegrees, entryPoint, exitPoint, pathIn, pathOut, motionStyle
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let stationNumber = try c.decode(Int.self, forKey: .stationNumber)
        let kind = try c.decode(StationKind.self, forKey: .kind)
        let rect = try c.decode(VenueRect.self, forKey: .rect)
        let polygon = try c.decodeIfPresent([VenuePoint].self, forKey: .polygon) ?? []
        let headingDegrees = try c.decodeIfPresent(Double.self, forKey: .headingDegrees) ?? -90
        let entryPoint = try c.decode(VenuePoint.self, forKey: .entryPoint)
        let exitPoint = try c.decode(VenuePoint.self, forKey: .exitPoint)
        let pathIn = try c.decodeIfPresent([VenuePoint].self, forKey: .pathIn) ?? []
        let pathOut = try c.decodeIfPresent([VenuePoint].self, forKey: .pathOut) ?? []
        let motionStyle = try c.decode(StationMotionStyle.self, forKey: .motionStyle)

        self.init(
            stationNumber: stationNumber,
            kind: kind,
            rect: rect,
            entryPoint: entryPoint,
            exitPoint: exitPoint,
            motionStyle: motionStyle,
            polygon: polygon,
            headingDegrees: headingDegrees,
            pathIn: pathIn,
            pathOut: pathOut
        )
    }

    static func rectCorners(_ rect: VenueRect) -> [VenuePoint] {
        [
            VenuePoint(x: rect.minX, y: rect.minY),
            VenuePoint(x: rect.maxX, y: rect.minY),
            VenuePoint(x: rect.maxX, y: rect.maxY),
            VenuePoint(x: rect.minX, y: rect.maxY)
        ]
    }
}

/// Complete normalized 2D arena specification for a HYROX race venue.
public struct HyroxVenue: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let code: String
    public let defaultName: String
    public let venueHallName: String
    public let cityKeywords: [String]
    public let countryCode: String
    public let region: VenueRegion
    public let archetype: VenueArchetype
    public let topology: VenueTopology
    public let isOfficialMap: Bool
    public let trackDirection: VenueTrackDirection
    public let trackWidthRatio: Double
    public let hallWidthMeters: Int
    public let hallDepthMeters: Int
    public let trackLengthMeters: Int
    public let run1Laps: Double
    public let standardRunLaps: Double
    public let roxZoneTransitMeters: Int
    public let cornersPerLap: Int
    public let hallFootprintPolygon: [VenuePoint]
    public let hallZones: [VenueZoneDivision]
    public let runDistancesMeters: [Int]
    public let inArchSightings: [Int]
    public let outerTrackWaypoints: [VenuePoint]
    public let startTunnelPoint: VenuePoint
    public let inArchPoint: VenuePoint
    public let outArchPoint: VenuePoint
    public let wallBallInArchPoint: VenuePoint
    public let finishArchPoint: VenuePoint
    public let hydrationPoint: VenuePoint
    public let hydrationPoints: [VenuePoint]
    public let medicPoints: [VenuePoint]
    public let roxZoneRect: VenueRect
    public let roxZonePolygons: [[VenuePoint]]
    public let ancillaryZones: [VenueAncillaryZone]
    public let stationBays: [StationBayLayout]

    public var aspectRatio: Double {
        Double(hallWidthMeters) / Double(max(hallDepthMeters, 1))
    }

    public init(
        id: String,
        code: String,
        defaultName: String,
        venueHallName: String,
        cityKeywords: [String],
        countryCode: String = "UN",
        region: VenueRegion = .koreaAsia,
        archetype: VenueArchetype,
        topology: VenueTopology? = nil,
        hallWidthMeters: Int = 200,
        hallDepthMeters: Int = 100,
        trackLengthMeters: Int,
        run1Laps: Double,
        standardRunLaps: Double,
        roxZoneTransitMeters: Int,
        cornersPerLap: Int,
        hallFootprintPolygon: [VenuePoint] = [
            VenuePoint(x: 0.03, y: 0.06),
            VenuePoint(x: 0.97, y: 0.06),
            VenuePoint(x: 0.97, y: 0.94),
            VenuePoint(x: 0.03, y: 0.94)
        ],
        hallZones: [VenueZoneDivision] = [],
        runDistancesMeters: [Int] = Array(repeating: 1000, count: 8),
        inArchSightings: [Int]? = nil,
        outerTrackWaypoints: [VenuePoint],
        startTunnelPoint: VenuePoint,
        inArchPoint: VenuePoint,
        outArchPoint: VenuePoint,
        wallBallInArchPoint: VenuePoint? = nil,
        finishArchPoint: VenuePoint,
        hydrationPoint: VenuePoint? = nil,
        roxZoneRect: VenueRect,
        stationBays: [StationBayLayout],
        isOfficialMap: Bool = false,
        trackDirection: VenueTrackDirection = .counterClockwise,
        trackWidthRatio: Double = 0.062,
        roxZonePolygons: [[VenuePoint]] = [],
        ancillaryZones: [VenueAncillaryZone] = [],
        hydrationPoints: [VenuePoint] = [],
        medicPoints: [VenuePoint] = []
    ) {
        self.id = id
        self.code = code
        self.defaultName = defaultName
        self.venueHallName = venueHallName
        self.cityKeywords = cityKeywords
        self.countryCode = countryCode
        self.region = region
        self.archetype = archetype
        self.topology = topology ?? VenueTopology.defaultTopology(for: archetype)
        self.isOfficialMap = isOfficialMap
        self.trackDirection = trackDirection
        self.trackWidthRatio = trackWidthRatio
        self.hallWidthMeters = hallWidthMeters
        self.hallDepthMeters = hallDepthMeters
        self.trackLengthMeters = trackLengthMeters
        self.run1Laps = run1Laps
        self.standardRunLaps = standardRunLaps
        self.roxZoneTransitMeters = roxZoneTransitMeters
        self.cornersPerLap = cornersPerLap
        self.hallFootprintPolygon = hallFootprintPolygon
        self.hallZones = hallZones
        self.runDistancesMeters = runDistancesMeters
        if let inArchSightings, inArchSightings.count == 8 {
            self.inArchSightings = inArchSightings
        } else {
            let r1 = max(Int(ceil(run1Laps)), 1)
            let std = max(Int(ceil(standardRunLaps)), 1)
            self.inArchSightings = [r1, std, std, std, std, std, std, std]
        }
        self.outerTrackWaypoints = outerTrackWaypoints
        self.startTunnelPoint = startTunnelPoint
        self.inArchPoint = inArchPoint
        self.outArchPoint = outArchPoint
        self.wallBallInArchPoint = wallBallInArchPoint ?? inArchPoint
        self.finishArchPoint = finishArchPoint
        let resolvedHydration = hydrationPoint ?? hydrationPoints.first ?? roxZoneRect.center
        self.hydrationPoint = resolvedHydration
        self.hydrationPoints = hydrationPoints.isEmpty ? [resolvedHydration] : hydrationPoints
        self.medicPoints = medicPoints
        self.roxZoneRect = roxZoneRect
        self.roxZonePolygons = roxZonePolygons.isEmpty ? [StationBayLayout.rectCorners(roxZoneRect)] : roxZonePolygons
        self.ancillaryZones = ancillaryZones
        self.stationBays = stationBays
    }

    private enum CodingKeys: String, CodingKey {
        case id, code, defaultName, venueHallName, cityKeywords, countryCode, region, archetype, topology
        case isOfficialMap, trackDirection, trackWidthRatio
        case hallWidthMeters, hallDepthMeters, trackLengthMeters, run1Laps, standardRunLaps
        case roxZoneTransitMeters, cornersPerLap, hallFootprintPolygon, hallZones
        case runDistancesMeters, inArchSightings, outerTrackWaypoints
        case startTunnelPoint, inArchPoint, outArchPoint, wallBallInArchPoint, finishArchPoint
        case hydrationPoint, hydrationPoints, medicPoints, roxZoneRect, roxZonePolygons, ancillaryZones, stationBays
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let id = try c.decode(String.self, forKey: .id)
        let code = try c.decode(String.self, forKey: .code)
        let defaultName = try c.decode(String.self, forKey: .defaultName)
        let venueHallName = try c.decode(String.self, forKey: .venueHallName)
        let cityKeywords = try c.decode([String].self, forKey: .cityKeywords)
        let countryCode = try c.decodeIfPresent(String.self, forKey: .countryCode) ?? "UN"
        let region = try c.decode(VenueRegion.self, forKey: .region)
        let archetype = try c.decode(VenueArchetype.self, forKey: .archetype)
        let topology = try c.decodeIfPresent(VenueTopology.self, forKey: .topology)
        let isOfficialMap = try c.decodeIfPresent(Bool.self, forKey: .isOfficialMap) ?? false
        let trackDirection = try c.decodeIfPresent(VenueTrackDirection.self, forKey: .trackDirection) ?? .counterClockwise
        let trackWidthRatio = try c.decodeIfPresent(Double.self, forKey: .trackWidthRatio) ?? 0.062
        let hallWidthMeters = try c.decode(Int.self, forKey: .hallWidthMeters)
        let hallDepthMeters = try c.decode(Int.self, forKey: .hallDepthMeters)
        let trackLengthMeters = try c.decode(Int.self, forKey: .trackLengthMeters)
        let run1Laps = try c.decode(Double.self, forKey: .run1Laps)
        let standardRunLaps = try c.decode(Double.self, forKey: .standardRunLaps)
        let roxZoneTransitMeters = try c.decode(Int.self, forKey: .roxZoneTransitMeters)
        let cornersPerLap = try c.decode(Int.self, forKey: .cornersPerLap)
        let hallFootprintPolygon = try c.decode([VenuePoint].self, forKey: .hallFootprintPolygon)
        let hallZones = try c.decode([VenueZoneDivision].self, forKey: .hallZones)
        let runDistancesMeters = try c.decode([Int].self, forKey: .runDistancesMeters)
        let inArchSightings = try c.decode([Int].self, forKey: .inArchSightings)
        let outerTrackWaypoints = try c.decode([VenuePoint].self, forKey: .outerTrackWaypoints)
        let startTunnelPoint = try c.decode(VenuePoint.self, forKey: .startTunnelPoint)
        let inArchPoint = try c.decode(VenuePoint.self, forKey: .inArchPoint)
        let outArchPoint = try c.decode(VenuePoint.self, forKey: .outArchPoint)
        let wallBallInArchPoint = try c.decode(VenuePoint.self, forKey: .wallBallInArchPoint)
        let finishArchPoint = try c.decode(VenuePoint.self, forKey: .finishArchPoint)
        let hydrationPoint = try c.decode(VenuePoint.self, forKey: .hydrationPoint)
        let hydrationPoints = try c.decodeIfPresent([VenuePoint].self, forKey: .hydrationPoints) ?? []
        let medicPoints = try c.decodeIfPresent([VenuePoint].self, forKey: .medicPoints) ?? []
        let roxZoneRect = try c.decode(VenueRect.self, forKey: .roxZoneRect)
        let roxZonePolygons = try c.decodeIfPresent([[VenuePoint]].self, forKey: .roxZonePolygons) ?? []
        let ancillaryZones = try c.decodeIfPresent([VenueAncillaryZone].self, forKey: .ancillaryZones) ?? []
        let stationBays = try c.decode([StationBayLayout].self, forKey: .stationBays)

        self.init(
            id: id,
            code: code,
            defaultName: defaultName,
            venueHallName: venueHallName,
            cityKeywords: cityKeywords,
            countryCode: countryCode,
            region: region,
            archetype: archetype,
            topology: topology,
            hallWidthMeters: hallWidthMeters,
            hallDepthMeters: hallDepthMeters,
            trackLengthMeters: trackLengthMeters,
            run1Laps: run1Laps,
            standardRunLaps: standardRunLaps,
            roxZoneTransitMeters: roxZoneTransitMeters,
            cornersPerLap: cornersPerLap,
            hallFootprintPolygon: hallFootprintPolygon,
            hallZones: hallZones,
            runDistancesMeters: runDistancesMeters,
            inArchSightings: inArchSightings,
            outerTrackWaypoints: outerTrackWaypoints,
            startTunnelPoint: startTunnelPoint,
            inArchPoint: inArchPoint,
            outArchPoint: outArchPoint,
            wallBallInArchPoint: wallBallInArchPoint,
            finishArchPoint: finishArchPoint,
            hydrationPoint: hydrationPoint,
            roxZoneRect: roxZoneRect,
            stationBays: stationBays,
            isOfficialMap: isOfficialMap,
            trackDirection: trackDirection,
            trackWidthRatio: trackWidthRatio,
            roxZonePolygons: roxZonePolygons,
            ancillaryZones: ancillaryZones,
            hydrationPoints: hydrationPoints,
            medicPoints: medicPoints
        )
    }

    func withMergedKeywords(_ extra: [String]) -> HyroxVenue {
        var seen = Set(cityKeywords.map { $0.lowercased() })
        var merged = cityKeywords
        for keyword in extra {
            let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let lower = trimmed.lowercased()
            if seen.insert(lower).inserted {
                merged.append(trimmed)
            }
        }
        return HyroxVenue(
            id: id,
            code: code,
            defaultName: defaultName,
            venueHallName: venueHallName,
            cityKeywords: merged,
            countryCode: countryCode,
            region: region,
            archetype: archetype,
            topology: topology,
            hallWidthMeters: hallWidthMeters,
            hallDepthMeters: hallDepthMeters,
            trackLengthMeters: trackLengthMeters,
            run1Laps: run1Laps,
            standardRunLaps: standardRunLaps,
            roxZoneTransitMeters: roxZoneTransitMeters,
            cornersPerLap: cornersPerLap,
            hallFootprintPolygon: hallFootprintPolygon,
            hallZones: hallZones,
            runDistancesMeters: runDistancesMeters,
            inArchSightings: inArchSightings,
            outerTrackWaypoints: outerTrackWaypoints,
            startTunnelPoint: startTunnelPoint,
            inArchPoint: inArchPoint,
            outArchPoint: outArchPoint,
            wallBallInArchPoint: wallBallInArchPoint,
            finishArchPoint: finishArchPoint,
            hydrationPoint: hydrationPoint,
            roxZoneRect: roxZoneRect,
            stationBays: stationBays,
            isOfficialMap: isOfficialMap,
            trackDirection: trackDirection,
            trackWidthRatio: trackWidthRatio,
            roxZonePolygons: roxZonePolygons,
            ancillaryZones: ancillaryZones,
            hydrationPoints: hydrationPoints,
            medicPoints: medicPoints
        )
    }

    public func runDistanceMeters(forRunIndex runIndex: Int) -> Int {
        guard !runDistancesMeters.isEmpty else { return 1000 }
        let idx = min(max(runIndex - 1, 0), runDistancesMeters.count - 1)
        return runDistancesMeters[idx]
    }

    public func inArchSighting(forRunIndex runIndex: Int) -> Int {
        guard !inArchSightings.isEmpty else {
            return max(Int(ceil(lapCount(forRunIndex: runIndex))), 1)
        }
        let idx = min(max(runIndex - 1, 0), inArchSightings.count - 1)
        return max(inArchSightings[idx], 1)
    }

    public func usesWallBallArch(forRunIndex runIndex: Int) -> Bool {
        runIndex == 8
    }

    public func lapCount(forRunIndex runIndex: Int) -> Double {
        if runIndex == 1 {
            return run1Laps
        } else if runIndex == 8 {
            let raw = Double(runDistanceMeters(forRunIndex: 8)) / Double(max(trackLengthMeters, 1))
            return (raw * 10.0).rounded() / 10.0
        } else {
            return standardRunLaps
        }
    }

    public func inArchPassesBeforeEntry(forRunIndex runIndex: Int) -> Int {
        max(inArchSighting(forRunIndex: runIndex) - 1, 0)
    }

    public func targetLapDuration(forRunDuration seconds: TimeInterval, runIndex: Int) -> TimeInterval {
        seconds / max(lapCount(forRunIndex: runIndex), 0.1)
    }

    public func bay(for kind: StationKind) -> StationBayLayout? {
        stationBays.first { $0.kind == kind }
    }
}

/// Global HYROX venue catalog built from bundled v2 official/estimated maps with minimal watchOS fallback.
public enum VenueCatalog {

    /// Minimal built-in fallback used only when `venues_global.json` is unavailable (e.g. watchOS).
    public static let flagshipVenues: [HyroxVenue] = [
        seoulKintexFallback,
        incheonConvensiaFallback
    ]

    public static let all: [HyroxVenue] = buildMergedCatalog()

    public static var officialVenues: [HyroxVenue] {
        all.filter(\.isOfficialMap)
    }

    public static var defaultVenue: HyroxVenue { all[0] }

    public static func venues(in region: VenueRegion) -> [HyroxVenue] {
        all.filter { $0.region == region }
    }

    public static func venue(withId id: String) -> HyroxVenue? {
        all.first { $0.id == id }
    }

    public static func search(_ query: String, in region: VenueRegion? = nil) -> [HyroxVenue] {
        let base = region.map { venues(in: $0) } ?? all
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return base }
        let needle = trimmed.lowercased()
        return base.filter { venue in
            venue.defaultName.lowercased().contains(needle)
                || venue.venueHallName.lowercased().contains(needle)
                || venue.code.lowercased().contains(needle)
                || venue.countryCode.lowercased().contains(needle)
                || venue.topology.displayName.lowercased().contains(needle)
                || venue.cityKeywords.contains { $0.lowercased().contains(needle) }
        }
    }

    private static func buildMergedCatalog() -> [HyroxVenue] {
        let records = VenueBlueprintCompiler.loadBundledGlobalVenues()
        guard !records.isEmpty else {
            return flagshipVenues
        }

        // Deduplicate by venue id, preferring official exactLayout records and merging any extra keywords.
        var orderedIds: [String] = []
        var byId: [String: HyroxVenue] = [:]

        for record in records {
            let compiled = VenueBlueprintCompiler.compile(record)
            if let existing = byId[compiled.id] {
                if !existing.isOfficialMap && compiled.isOfficialMap {
                    byId[compiled.id] = compiled.withMergedKeywords(existing.cityKeywords)
                } else {
                    byId[compiled.id] = existing.withMergedKeywords(compiled.cityKeywords)
                }
            } else {
                orderedIds.append(compiled.id)
                byId[compiled.id] = compiled
            }
        }

        let deduplicated = orderedIds.compactMap { byId[$0] }
        let seoul = deduplicated.first { $0.id == "seoul-kintex" }
        let incheon = deduplicated.first { $0.id == "incheon-convensia" }
        let otherOfficial = deduplicated.filter {
            $0.isOfficialMap && $0.id != "seoul-kintex" && $0.id != "incheon-convensia"
        }
        let estimated = deduplicated.filter {
            !$0.isOfficialMap && $0.id != "seoul-kintex" && $0.id != "incheon-convensia"
        }

        var result: [HyroxVenue] = []
        result.reserveCapacity(deduplicated.count)
        if let seoul { result.append(seoul) }
        if let incheon { result.append(incheon) }
        result.append(contentsOf: otherOfficial)
        result.append(contentsOf: estimated)
        return result
    }

    public static func match(for target: RaceTarget?) -> HyroxVenue {
        guard let target else { return defaultVenue }
        if let city = target.city, let matched = matchIfFound(eventText: city) {
            return matched
        }
        return match(eventText: target.eventName)
    }

    public static func match(eventText: String?) -> HyroxVenue {
        matchIfFound(eventText: eventText) ?? defaultVenue
    }

    private static func matchIfFound(eventText: String?) -> HyroxVenue? {
        guard let raw = eventText?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        let normalized = raw.lowercased()
        // Pick the venue with the longest matching keyword so specific names
        // (e.g. "London Olympia") beat generic city keywords (e.g. "London").
        var bestMatch: (venue: HyroxVenue, score: Int)?
        for venue in all {
            let maxLen = venue.cityKeywords
                .filter { normalized.contains($0.lowercased()) }
                .map(\.count)
                .max()
            if let len = maxLen {
                let weighted = len + 100 // Exact keyword containment wins over substring match
                if bestMatch == nil || weighted > bestMatch!.score {
                    bestMatch = (venue, weighted)
                }
            } else if normalized.count >= 2 {
                let haystacks = [venue.defaultName.lowercased(), venue.venueHallName.lowercased()]
                    + venue.cityKeywords.map { $0.lowercased() }
                if haystacks.contains(where: { $0.contains(normalized) }) {
                    let score = normalized.count
                    if bestMatch == nil || score > bestMatch!.score {
                        bestMatch = (venue, score)
                    }
                }
            }
        }
        return bestMatch?.venue
    }

    // MARK: - Minimal watchOS Fallbacks

    private static func motionStyle(for kind: StationKind) -> StationMotionStyle {
        switch kind {
        case .skiErg, .rowing:
            return .ergRow
        case .sledPush, .sledPull, .burpeeBroadJumps, .sandbagLunges:
            return .shuttleLane
        case .farmersCarry:
            return .carryLoop
        case .wallBalls:
            return .targetRig
        case .custom:
            return .shuttleLane
        }
    }

    private static func makeFallbackBay(
        _ number: Int,
        _ kind: StationKind,
        x: Double,
        y: Double,
        w: Double,
        h: Double,
        entryOffset: (Double, Double),
        exitOffset: (Double, Double)
    ) -> StationBayLayout {
        let rect = VenueRect(x: x, y: y, width: w, height: h)
        return StationBayLayout(
            stationNumber: number,
            kind: kind,
            rect: rect,
            entryPoint: VenuePoint(x: x + w * entryOffset.0, y: y + h * entryOffset.1),
            exitPoint: VenuePoint(x: x + w * exitOffset.0, y: y + h * exitOffset.1),
            motionStyle: motionStyle(for: kind)
        )
    }

    private static let seoulKintexFallback: HyroxVenue = {
        let bays: [StationBayLayout] = [
            makeFallbackBay(1, .skiErg, x: 0.14, y: 0.48, w: 0.04, h: 0.31, entryOffset: (0.35, 1.0), exitOffset: (0.70, 1.0)),
            makeFallbackBay(2, .sledPush, x: 0.19, y: 0.45, w: 0.16, h: 0.34, entryOffset: (0.35, 1.0), exitOffset: (0.70, 1.0)),
            makeFallbackBay(3, .sledPull, x: 0.37, y: 0.45, w: 0.17, h: 0.34, entryOffset: (0.35, 1.0), exitOffset: (0.70, 1.0)),
            makeFallbackBay(4, .burpeeBroadJumps, x: 0.56, y: 0.40, w: 0.05, h: 0.39, entryOffset: (0.35, 1.0), exitOffset: (0.70, 1.0)),
            makeFallbackBay(5, .rowing, x: 0.62, y: 0.48, w: 0.05, h: 0.31, entryOffset: (0.35, 1.0), exitOffset: (0.70, 1.0)),
            makeFallbackBay(6, .farmersCarry, x: 0.68, y: 0.48, w: 0.04, h: 0.31, entryOffset: (0.35, 1.0), exitOffset: (0.70, 1.0)),
            makeFallbackBay(7, .sandbagLunges, x: 0.73, y: 0.48, w: 0.07, h: 0.31, entryOffset: (0.35, 1.0), exitOffset: (0.70, 1.0)),
            makeFallbackBay(8, .wallBalls, x: 0.85, y: 0.52, w: 0.08, h: 0.27, entryOffset: (0.50, 1.0), exitOffset: (0.50, 0.0))
        ]
        return HyroxVenue(
            id: "seoul-kintex",
            code: "SEL",
            defaultName: "HYROX Seoul (KINTEX)",
            venueHallName: "KINTEX Exhibition Center 2 · Official Map",
            cityKeywords: ["seoul", "kintex", "goyang", "ilsan", "서울", "킨텍스", "고양", "일산"],
            countryCode: "KR",
            region: .koreaAsia,
            archetype: .multiLapConvention,
            topology: .columnedSteppedHall,
            hallWidthMeters: 216,
            hallDepthMeters: 104,
            trackLengthMeters: 465,
            run1Laps: 2.0,
            standardRunLaps: 2.2,
            roxZoneTransitMeters: 115,
            cornersPerLap: 4,
            hallFootprintPolygon: [
                VenuePoint(x: 0.02, y: 0.03),
                VenuePoint(x: 0.98, y: 0.03),
                VenuePoint(x: 0.98, y: 0.97),
                VenuePoint(x: 0.02, y: 0.97)
            ],
            hallZones: [
                VenueZoneDivision(id: "kintex-west", label: "WARM-UP · RELAY", rect: VenueRect(x: 0.02, y: 0.09, width: 0.08, height: 0.77)),
                VenueZoneDivision(id: "kintex-rox", label: "ROXZONE CORRIDOR", rect: VenueRect(x: 0.18, y: 0.79, width: 0.74, height: 0.07))
            ],
            runDistancesMeters: [920, 1010, 1010, 1010, 1010, 1010, 1010, 1020],
            inArchSightings: [2, 2, 2, 2, 2, 2, 2, 2],
            outerTrackWaypoints: [
                VenuePoint(x: 0.94, y: 0.91),
                VenuePoint(x: 0.97, y: 0.91),
                VenuePoint(x: 0.97, y: 0.14),
                VenuePoint(x: 0.56, y: 0.14),
                VenuePoint(x: 0.12, y: 0.14),
                VenuePoint(x: 0.12, y: 0.91),
                VenuePoint(x: 0.22, y: 0.91),
                VenuePoint(x: 0.55, y: 0.91),
                VenuePoint(x: 0.91, y: 0.91)
            ],
            startTunnelPoint: VenuePoint(x: 0.05, y: 0.91),
            inArchPoint: VenuePoint(x: 0.22, y: 0.87),
            outArchPoint: VenuePoint(x: 0.91, y: 0.87),
            wallBallInArchPoint: VenuePoint(x: 0.22, y: 0.87),
            finishArchPoint: VenuePoint(x: 0.89, y: 0.46),
            hydrationPoint: VenuePoint(x: 0.55, y: 0.84),
            roxZoneRect: VenueRect(x: 0.18, y: 0.79, width: 0.75, height: 0.07),
            stationBays: bays,
            isOfficialMap: true,
            trackDirection: .counterClockwise,
            trackWidthRatio: 0.068
        )
    }()

    private static let incheonConvensiaFallback: HyroxVenue = {
        let bays: [StationBayLayout] = [
            makeFallbackBay(1, .skiErg, x: 0.16, y: 0.26, w: 0.09, h: 0.19, entryOffset: (0.50, 0.0), exitOffset: (0.50, 0.0)),
            makeFallbackBay(2, .sledPush, x: 0.26, y: 0.26, w: 0.14, h: 0.22, entryOffset: (0.50, 0.0), exitOffset: (0.50, 0.0)),
            makeFallbackBay(3, .sledPull, x: 0.16, y: 0.50, w: 0.22, h: 0.21, entryOffset: (1.0, 0.50), exitOffset: (1.0, 0.50)),
            makeFallbackBay(4, .burpeeBroadJumps, x: 0.42, y: 0.26, w: 0.17, h: 0.16, entryOffset: (0.50, 0.0), exitOffset: (0.50, 0.0)),
            makeFallbackBay(5, .rowing, x: 0.61, y: 0.26, w: 0.11, h: 0.18, entryOffset: (0.50, 0.0), exitOffset: (0.50, 0.0)),
            makeFallbackBay(6, .farmersCarry, x: 0.73, y: 0.26, w: 0.11, h: 0.18, entryOffset: (0.50, 0.0), exitOffset: (0.50, 0.0)),
            makeFallbackBay(7, .sandbagLunges, x: 0.62, y: 0.48, w: 0.21, h: 0.22, entryOffset: (0.0, 0.50), exitOffset: (0.0, 0.50)),
            makeFallbackBay(8, .wallBalls, x: 0.43, y: 0.53, w: 0.16, h: 0.14, entryOffset: (0.50, 0.0), exitOffset: (0.60, 1.0))
        ]
        return HyroxVenue(
            id: "incheon-convensia",
            code: "ICN",
            defaultName: "HYROX Incheon",
            venueHallName: "Songdo ConvensiA · Halls 1–4 Official",
            cityKeywords: ["incheon", "songdo", "convensia", "인천", "송도", "컨벤시아"],
            countryCode: "KR",
            region: .koreaAsia,
            archetype: .multiLapConvention,
            topology: .multiHallTruss,
            hallWidthMeters: 196,
            hallDepthMeters: 92,
            trackLengthMeters: 410,
            run1Laps: 2.5,
            standardRunLaps: 2.4,
            roxZoneTransitMeters: 90,
            cornersPerLap: 4,
            hallFootprintPolygon: [
                VenuePoint(x: 0.025, y: 0.06),
                VenuePoint(x: 0.975, y: 0.06),
                VenuePoint(x: 0.975, y: 0.94),
                VenuePoint(x: 0.025, y: 0.94)
            ],
            hallZones: [
                VenueZoneDivision(id: "h1", label: "HALL 1", rect: VenueRect(x: 0.05, y: 0.08, width: 0.22, height: 0.84)),
                VenueZoneDivision(id: "h2", label: "HALL 2", rect: VenueRect(x: 0.27, y: 0.08, width: 0.23, height: 0.84)),
                VenueZoneDivision(id: "h3", label: "HALL 3", rect: VenueRect(x: 0.50, y: 0.08, width: 0.23, height: 0.84)),
                VenueZoneDivision(id: "h4", label: "HALL 4", rect: VenueRect(x: 0.73, y: 0.08, width: 0.22, height: 0.84))
            ],
            runDistancesMeters: [1030, 995, 995, 995, 995, 995, 995, 1000],
            inArchSightings: [3, 3, 3, 3, 3, 3, 3, 3],
            outerTrackWaypoints: [
                VenuePoint(x: 0.57, y: 0.14),
                VenuePoint(x: 0.42, y: 0.14),
                VenuePoint(x: 0.10, y: 0.14),
                VenuePoint(x: 0.10, y: 0.86),
                VenuePoint(x: 0.90, y: 0.86),
                VenuePoint(x: 0.90, y: 0.14)
            ],
            startTunnelPoint: VenuePoint(x: 0.04, y: 0.82),
            inArchPoint: VenuePoint(x: 0.43, y: 0.175),
            outArchPoint: VenuePoint(x: 0.57, y: 0.175),
            wallBallInArchPoint: VenuePoint(x: 0.43, y: 0.175),
            finishArchPoint: VenuePoint(x: 0.53, y: 0.72),
            hydrationPoint: VenuePoint(x: 0.605, y: 0.195),
            roxZoneRect: VenueRect(x: 0.155, y: 0.205, width: 0.69, height: 0.50),
            stationBays: bays,
            isOfficialMap: true,
            trackDirection: .counterClockwise,
            trackWidthRatio: 0.065
        )
    }()
}
