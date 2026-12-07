//
//  VenueBlueprintCompiler.swift
//  HyroxCore
//
//  Created by bbdyno on 12/7/26.
//

import Foundation

/// Architectural floorplan topology used to classify and procedurally compile HYROX venues.
public enum VenueTopology: String, Codable, CaseIterable, Hashable, Sendable {
    case multiHallTruss
    case columnedSteppedHall
    case waterfrontFan
    case chicaneMultiHall
    case skyDomeSplit
    case ovalStadium
    case domeAnnexHybrid
    case singleLapBoulevard
    case compactVault4Lap
    case curvedHangarApron
    case cruciformNave
    case narrowPier

    public var displayName: String {
        switch self {
        case .multiHallTruss: return "Multi-Hall Truss"
        case .columnedSteppedHall: return "Stepped Column Hall"
        case .waterfrontFan: return "Waterfront Curved Hall"
        case .chicaneMultiHall: return "Chicane Multi-Hall"
        case .skyDomeSplit: return "Split Sky-Dome"
        case .ovalStadium: return "Oval Stadium Bowl"
        case .domeAnnexHybrid: return "Dome + Hall Annex"
        case .singleLapBoulevard: return "1-Lap Boulevard"
        case .compactVault4Lap: return "Compact 4-Lap Vault"
        case .curvedHangarApron: return "Curved Hangar + Apron"
        case .cruciformNave: return "Cruciform Nave"
        case .narrowPier: return "Narrow Pier Hall"
        }
    }

    /// Maps an existing `VenueArchetype` to its corresponding `VenueTopology`.
    public static func defaultTopology(for archetype: VenueArchetype) -> VenueTopology {
        switch archetype {
        case .multiLapConvention, .championshipGrid:
            return .multiHallTruss
        case .singleLapMega:
            return .singleLapBoulevard
        case .ovalStadium:
            return .ovalStadium
        case .narrowPier:
            return .narrowPier
        case .curvedHangar:
            return .curvedHangarApron
        case .cruciformHall:
            return .cruciformNave
        case .domeHybrid:
            return .domeAnnexHybrid
        }
    }
}

/// Exact ancillary landmark zone record decoded from `exactLayout` in v2 `venues_global.json`.
public struct ExactAncillaryRecord: Codable, Hashable, Sendable {
    public let kind: VenueAncillaryKind
    public let label: String
    public let polygon: [[Double]]

    public init(kind: VenueAncillaryKind, label: String, polygon: [[Double]]) {
        self.kind = kind
        self.label = label
        self.polygon = polygon
    }
}

/// Exact traced station bay record decoded from `exactLayout` in v2 `venues_global.json`.
public struct ExactStationBayRecord: Codable, Hashable, Sendable {
    public let stationNumber: Int
    public let kind: StationKind
    public let motionStyle: StationMotionStyle
    public let rect: [Double]
    public let polygon: [[Double]]?
    public let headingDegrees: Double?
    public let entryPoint: [Double]
    public let exitPoint: [Double]
    public let pathIn: [[Double]]?
    public let pathOut: [[Double]]?

    public init(
        stationNumber: Int,
        kind: StationKind,
        motionStyle: StationMotionStyle,
        rect: [Double],
        polygon: [[Double]]? = nil,
        headingDegrees: Double? = nil,
        entryPoint: [Double],
        exitPoint: [Double],
        pathIn: [[Double]]? = nil,
        pathOut: [[Double]]? = nil
    ) {
        self.stationNumber = stationNumber
        self.kind = kind
        self.motionStyle = motionStyle
        self.rect = rect
        self.polygon = polygon
        self.headingDegrees = headingDegrees
        self.entryPoint = entryPoint
        self.exitPoint = exitPoint
        self.pathIn = pathIn
        self.pathOut = pathOut
    }

    private enum CodingKeys: String, CodingKey {
        case stationNumber, kind, motionStyle, rect, polygon, headingDegrees, entryPoint, exitPoint, pathIn, pathOut
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.stationNumber = try c.decode(Int.self, forKey: .stationNumber)
        if let rawKind = try? c.decode(String.self, forKey: .kind) {
            self.kind = StationKind.standardOrder.first { $0.dataKey == rawKind } ?? .custom(name: rawKind)
        } else {
            self.kind = try c.decode(StationKind.self, forKey: .kind)
        }
        self.motionStyle = try c.decode(StationMotionStyle.self, forKey: .motionStyle)
        self.rect = try c.decode([Double].self, forKey: .rect)
        self.polygon = try c.decodeIfPresent([[Double]].self, forKey: .polygon)
        self.headingDegrees = try c.decodeIfPresent(Double.self, forKey: .headingDegrees)
        self.entryPoint = try c.decode([Double].self, forKey: .entryPoint)
        self.exitPoint = try c.decode([Double].self, forKey: .exitPoint)
        self.pathIn = try c.decodeIfPresent([[Double]].self, forKey: .pathIn)
        self.pathOut = try c.decodeIfPresent([[Double]].self, forKey: .pathOut)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(stationNumber, forKey: .stationNumber)
        try c.encode(kind.dataKey ?? kind.displayName, forKey: .kind)
        try c.encode(motionStyle, forKey: .motionStyle)
        try c.encode(rect, forKey: .rect)
        try c.encodeIfPresent(polygon, forKey: .polygon)
        try c.encodeIfPresent(headingDegrees, forKey: .headingDegrees)
        try c.encode(entryPoint, forKey: .entryPoint)
        try c.encode(exitPoint, forKey: .exitPoint)
        try c.encodeIfPresent(pathIn, forKey: .pathIn)
        try c.encodeIfPresent(pathOut, forKey: .pathOut)
    }
}

/// Pixel-exact traced arena specification decoded from v2 `venues_global.json`.
public struct ExactLayoutRecord: Codable, Hashable, Sendable {
    public let hallFootprintPolygon: [[Double]]
    public let outerTrackWaypoints: [[Double]]
    public let roxZonePolygons: [[[Double]]]
    public let startTunnelPoint: [Double]
    public let inArchPoint: [Double]
    public let outArchPoint: [Double]
    public let wallBallInArchPoint: [Double]
    public let finishArchPoint: [Double]
    public let hydrationPoints: [[Double]]?
    public let medicPoints: [[Double]]?
    public let ancillaryZones: [ExactAncillaryRecord]?
    public let stationBays: [ExactStationBayRecord]

    public init(
        hallFootprintPolygon: [[Double]],
        outerTrackWaypoints: [[Double]],
        roxZonePolygons: [[[Double]]],
        startTunnelPoint: [Double],
        inArchPoint: [Double],
        outArchPoint: [Double],
        wallBallInArchPoint: [Double],
        finishArchPoint: [Double],
        hydrationPoints: [[Double]]? = nil,
        medicPoints: [[Double]]? = nil,
        ancillaryZones: [ExactAncillaryRecord]? = nil,
        stationBays: [ExactStationBayRecord]
    ) {
        self.hallFootprintPolygon = hallFootprintPolygon
        self.outerTrackWaypoints = outerTrackWaypoints
        self.roxZonePolygons = roxZonePolygons
        self.startTunnelPoint = startTunnelPoint
        self.inArchPoint = inArchPoint
        self.outArchPoint = outArchPoint
        self.wallBallInArchPoint = wallBallInArchPoint
        self.finishArchPoint = finishArchPoint
        self.hydrationPoints = hydrationPoints
        self.medicPoints = medicPoints
        self.ancillaryZones = ancillaryZones
        self.stationBays = stationBays
    }
}

/// Raw venue specification decoded from `venues_global.json` or an OTA blueprint update.
public struct VenueBlueprintRecord: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let code: String
    public let defaultName: String
    public let venueHallName: String
    public let countryCode: String
    public let region: VenueRegion
    public let topology: VenueTopology
    public let isOfficialMap: Bool
    public let trackDirection: VenueTrackDirection
    public let trackWidthRatio: Double
    public let hallWidthMeters: Int
    public let hallDepthMeters: Int
    public let trackLengthMeters: Int
    public let runDistancesMeters: [Int]
    public let inArchSightings: [Int]
    public let roxZoneTransitMeters: Int
    public let zoneLabels: [String]
    public let cityKeywords: [String]
    public let exactLayout: ExactLayoutRecord?

    public init(
        id: String,
        code: String,
        defaultName: String,
        venueHallName: String,
        countryCode: String,
        region: VenueRegion,
        topology: VenueTopology,
        hallWidthMeters: Int,
        hallDepthMeters: Int,
        trackLengthMeters: Int,
        runDistancesMeters: [Int],
        inArchSightings: [Int],
        roxZoneTransitMeters: Int,
        zoneLabels: [String],
        cityKeywords: [String],
        isOfficialMap: Bool = false,
        trackDirection: VenueTrackDirection = .counterClockwise,
        trackWidthRatio: Double = 0.062,
        exactLayout: ExactLayoutRecord? = nil
    ) {
        self.id = id
        self.code = code
        self.defaultName = defaultName
        self.venueHallName = venueHallName
        self.countryCode = countryCode
        self.region = region
        self.topology = topology
        self.isOfficialMap = isOfficialMap
        self.trackDirection = trackDirection
        self.trackWidthRatio = trackWidthRatio
        self.hallWidthMeters = hallWidthMeters
        self.hallDepthMeters = hallDepthMeters
        self.trackLengthMeters = trackLengthMeters
        self.runDistancesMeters = runDistancesMeters
        self.inArchSightings = inArchSightings
        self.roxZoneTransitMeters = roxZoneTransitMeters
        self.zoneLabels = zoneLabels
        self.cityKeywords = cityKeywords
        self.exactLayout = exactLayout
    }

    private enum CodingKeys: String, CodingKey {
        case id, code, defaultName, venueHallName, countryCode, region, topology
        case isOfficialMap, trackDirection, trackWidthRatio
        case hallWidthMeters, hallDepthMeters, trackLengthMeters
        case runDistancesMeters, inArchSightings, roxZoneTransitMeters
        case zoneLabels, cityKeywords, exactLayout
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.code = try c.decode(String.self, forKey: .code)
        self.defaultName = try c.decode(String.self, forKey: .defaultName)
        self.venueHallName = try c.decode(String.self, forKey: .venueHallName)
        self.countryCode = try c.decode(String.self, forKey: .countryCode)
        self.region = try c.decode(VenueRegion.self, forKey: .region)
        self.topology = try c.decode(VenueTopology.self, forKey: .topology)
        self.isOfficialMap = try c.decodeIfPresent(Bool.self, forKey: .isOfficialMap) ?? false
        self.trackDirection = try c.decodeIfPresent(VenueTrackDirection.self, forKey: .trackDirection) ?? .counterClockwise
        self.trackWidthRatio = try c.decodeIfPresent(Double.self, forKey: .trackWidthRatio) ?? 0.062
        self.hallWidthMeters = try c.decode(Int.self, forKey: .hallWidthMeters)
        self.hallDepthMeters = try c.decode(Int.self, forKey: .hallDepthMeters)
        self.trackLengthMeters = try c.decode(Int.self, forKey: .trackLengthMeters)
        self.runDistancesMeters = try c.decode([Int].self, forKey: .runDistancesMeters)
        self.inArchSightings = try c.decode([Int].self, forKey: .inArchSightings)
        self.roxZoneTransitMeters = try c.decode(Int.self, forKey: .roxZoneTransitMeters)
        self.zoneLabels = try c.decode([String].self, forKey: .zoneLabels)
        self.cityKeywords = try c.decode([String].self, forKey: .cityKeywords)
        self.exactLayout = try c.decodeIfPresent(ExactLayoutRecord.self, forKey: .exactLayout)
    }
}

/// Top-level JSON container for `venues_global.json`.
public struct VenueBlueprintDataset: Codable, Hashable, Sendable {
    public let schemaVersion: Int
    public let datasetVersion: String
    public let officialMapCount: Int?
    public let venueCount: Int
    public let venues: [VenueBlueprintRecord]

    public init(
        schemaVersion: Int,
        datasetVersion: String,
        officialMapCount: Int? = nil,
        venueCount: Int,
        venues: [VenueBlueprintRecord]
    ) {
        self.schemaVersion = schemaVersion
        self.datasetVersion = datasetVersion
        self.officialMapCount = officialMapCount
        self.venueCount = venueCount
        self.venues = venues
    }
}

/// User-editable per-venue override for topology, track length, run distances, and arch sightings.
public struct VenueCustomOverride: Codable, Hashable, Sendable {
    public var venueId: String
    public var topology: VenueTopology
    public var trackLengthMeters: Int
    public var run1Meters: Int
    public var run2To7Meters: Int
    public var run8Meters: Int
    public var run1ArchSighting: Int
    public var run2To7ArchSighting: Int
    public var run8ArchSighting: Int

    public init(
        venueId: String,
        topology: VenueTopology,
        trackLengthMeters: Int,
        run1Meters: Int,
        run2To7Meters: Int,
        run8Meters: Int,
        run1ArchSighting: Int,
        run2To7ArchSighting: Int,
        run8ArchSighting: Int
    ) {
        self.venueId = venueId
        self.topology = topology
        self.trackLengthMeters = trackLengthMeters
        self.run1Meters = run1Meters
        self.run2To7Meters = run2To7Meters
        self.run8Meters = run8Meters
        self.run1ArchSighting = run1ArchSighting
        self.run2To7ArchSighting = run2To7ArchSighting
        self.run8ArchSighting = run8ArchSighting
    }

    public init(from venue: HyroxVenue) {
        self.venueId = venue.id
        self.topology = venue.topology
        self.trackLengthMeters = venue.trackLengthMeters
        self.run1Meters = venue.runDistanceMeters(forRunIndex: 1)
        self.run2To7Meters = venue.runDistanceMeters(forRunIndex: 2)
        self.run8Meters = venue.runDistanceMeters(forRunIndex: 8)
        self.run1ArchSighting = venue.inArchSighting(forRunIndex: 1)
        self.run2To7ArchSighting = venue.inArchSighting(forRunIndex: 2)
        self.run8ArchSighting = venue.inArchSighting(forRunIndex: 8)
    }
}

/// Persistent store of per-venue custom overrides backed by `UserDefaults`.
public final class VenueCustomOverrideStore: @unchecked Sendable {
    public static let shared = VenueCustomOverrideStore()

    private let defaults: UserDefaults
    private let storageKey: String
    private let lock = NSLock()

    public init(defaults: UserDefaults = .standard, storageKey: String = "hyrox.venueCustomOverrides.v1") {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func override(for venueId: String) -> VenueCustomOverride? {
        lock.lock()
        defer { lock.unlock() }
        return loadAllLocked()[venueId]
    }

    public func hasOverride(for venueId: String) -> Bool {
        override(for: venueId) != nil
    }

    public func save(_ override: VenueCustomOverride) {
        lock.lock()
        defer { lock.unlock() }
        var map = loadAllLocked()
        map[override.venueId] = override
        persistLocked(map)
    }

    public func removeOverride(for venueId: String) {
        lock.lock()
        defer { lock.unlock() }
        var map = loadAllLocked()
        map.removeValue(forKey: venueId)
        persistLocked(map)
    }

    public func resolvedVenue(_ venue: HyroxVenue) -> HyroxVenue {
        guard let custom = override(for: venue.id) else {
            return venue
        }

        let safeTrack = max(custom.trackLengthMeters, 50)
        let r1 = max(custom.run1Meters, 100)
        let r27 = max(custom.run2To7Meters, 100)
        let r8 = max(custom.run8Meters, 100)
        let s1 = max(custom.run1ArchSighting, 1)
        let s27 = max(custom.run2To7ArchSighting, 1)
        let s8 = max(custom.run8ArchSighting, 1)

        let runDistances = [r1, r27, r27, r27, r27, r27, r27, r8]
        let sightings = [s1, s27, s27, s27, s27, s27, s27, s8]
        let run1Laps = VenueBlueprintCompiler.roundedLaps(distanceMeters: r1, trackLengthMeters: safeTrack)
        let standardRunLaps = VenueBlueprintCompiler.roundedLaps(distanceMeters: r27, trackLengthMeters: safeTrack)

        if custom.topology != venue.topology {
            let record = VenueBlueprintRecord(
                id: venue.id,
                code: venue.code,
                defaultName: venue.defaultName,
                venueHallName: venue.venueHallName,
                countryCode: venue.countryCode,
                region: venue.region,
                topology: custom.topology,
                hallWidthMeters: venue.hallWidthMeters,
                hallDepthMeters: venue.hallDepthMeters,
                trackLengthMeters: safeTrack,
                runDistancesMeters: runDistances,
                inArchSightings: sightings,
                roxZoneTransitMeters: venue.roxZoneTransitMeters,
                zoneLabels: venue.hallZones.map(\.label),
                cityKeywords: venue.cityKeywords,
                isOfficialMap: false,
                trackDirection: venue.trackDirection,
                trackWidthRatio: venue.trackWidthRatio
            )
            return VenueBlueprintCompiler.compile(record)
        }

        return HyroxVenue(
            id: venue.id,
            code: venue.code,
            defaultName: venue.defaultName,
            venueHallName: venue.venueHallName,
            cityKeywords: venue.cityKeywords,
            countryCode: venue.countryCode,
            region: venue.region,
            archetype: venue.archetype,
            topology: venue.topology,
            hallWidthMeters: venue.hallWidthMeters,
            hallDepthMeters: venue.hallDepthMeters,
            trackLengthMeters: safeTrack,
            run1Laps: run1Laps,
            standardRunLaps: standardRunLaps,
            roxZoneTransitMeters: venue.roxZoneTransitMeters,
            cornersPerLap: venue.cornersPerLap,
            hallFootprintPolygon: venue.hallFootprintPolygon,
            hallZones: venue.hallZones,
            runDistancesMeters: runDistances,
            inArchSightings: sightings,
            outerTrackWaypoints: venue.outerTrackWaypoints,
            startTunnelPoint: venue.startTunnelPoint,
            inArchPoint: venue.inArchPoint,
            outArchPoint: venue.outArchPoint,
            wallBallInArchPoint: venue.wallBallInArchPoint,
            finishArchPoint: venue.finishArchPoint,
            hydrationPoint: venue.hydrationPoint,
            roxZoneRect: venue.roxZoneRect,
            stationBays: venue.stationBays,
            isOfficialMap: venue.isOfficialMap,
            trackDirection: venue.trackDirection,
            trackWidthRatio: venue.trackWidthRatio,
            roxZonePolygons: venue.roxZonePolygons,
            ancillaryZones: venue.ancillaryZones,
            hydrationPoints: venue.hydrationPoints,
            medicPoints: venue.medicPoints
        )
    }

    private func loadAllLocked() -> [String: VenueCustomOverride] {
        guard let data = defaults.data(forKey: storageKey) else { return [:] }
        return (try? JSONDecoder().decode([String: VenueCustomOverride].self, from: data)) ?? [:]
    }

    private func persistLocked(_ map: [String: VenueCustomOverride]) {
        guard let data = try? JSONEncoder().encode(map) else { return }
        defaults.set(data, forKey: storageKey)
    }
}

/// Official v2 map & procedural blueprint compiler for global HYROX venues.
public enum VenueBlueprintCompiler {

    /// Loads bundled venue records from `venues_global.json` (gracefully returns `[]` on targets without the resource).
    public static func loadBundledGlobalVenues() -> [VenueBlueprintRecord] {
        guard let url = bundledGlobalVenuesURL(),
              let data = try? Data(contentsOf: url) else {
            return []
        }
        return (try? decodeRecords(from: data)) ?? []
    }

    /// Decodes a `VenueBlueprintDataset` (or `[VenueBlueprintRecord]`) JSON payload and compiles each record.
    public static func decodeGlobalVenues(from data: Data) throws -> [HyroxVenue] {
        let records = try decodeRecords(from: data)
        return records.map(compile(_:))
    }

    /// Compiles a single `VenueBlueprintRecord` into a full normalized `HyroxVenue`.
    public static func compile(_ record: VenueBlueprintRecord) -> HyroxVenue {
        let safeTrack = max(record.trackLengthMeters, 50)
        let safeDistances = normalizedDistances(record.runDistancesMeters)
        let safeSightings = normalizedSightings(
            record.inArchSightings,
            distances: safeDistances,
            trackLengthMeters: safeTrack
        )
        let run1Laps = roundedLaps(distanceMeters: safeDistances[0], trackLengthMeters: safeTrack)
        let standardRunLaps = roundedLaps(distanceMeters: safeDistances[1], trackLengthMeters: safeTrack)
        let resolvedArchetype = archetype(for: record.topology, trackLengthMeters: safeTrack)

        if let exact = record.exactLayout {
            return compileExactLayout(
                record: record,
                exact: exact,
                safeTrack: safeTrack,
                safeDistances: safeDistances,
                safeSightings: safeSightings,
                run1Laps: run1Laps,
                standardRunLaps: standardRunLaps,
                archetype: resolvedArchetype
            )
        }

        let hallWidth = max(record.hallWidthMeters, 60)
        let hallDepth = max(record.hallDepthMeters, 40)
        let baseFloorplan = compileFloorplan(
            topology: record.topology,
            venueId: record.id,
            zoneLabels: record.zoneLabels,
            hallWidthMeters: hallWidth,
            hallDepthMeters: hallDepth
        )
        let floorplan = finalizeEstimatedFloorplan(
            baseFloorplan,
            venueId: record.id,
            direction: record.trackDirection
        )

        return HyroxVenue(
            id: record.id,
            code: record.code,
            defaultName: record.defaultName,
            venueHallName: record.venueHallName,
            cityKeywords: record.cityKeywords,
            countryCode: record.countryCode,
            region: record.region,
            archetype: resolvedArchetype,
            topology: record.topology,
            hallWidthMeters: hallWidth,
            hallDepthMeters: hallDepth,
            trackLengthMeters: safeTrack,
            run1Laps: run1Laps,
            standardRunLaps: standardRunLaps,
            roxZoneTransitMeters: max(record.roxZoneTransitMeters, 20),
            cornersPerLap: floorplan.cornersPerLap,
            hallFootprintPolygon: floorplan.hallFootprintPolygon,
            hallZones: floorplan.hallZones,
            runDistancesMeters: safeDistances,
            inArchSightings: safeSightings,
            outerTrackWaypoints: floorplan.outerTrackWaypoints,
            startTunnelPoint: floorplan.startTunnelPoint,
            inArchPoint: floorplan.inArchPoint,
            outArchPoint: floorplan.outArchPoint,
            wallBallInArchPoint: floorplan.wallBallInArchPoint,
            finishArchPoint: floorplan.finishArchPoint,
            hydrationPoint: floorplan.hydrationPoint,
            roxZoneRect: floorplan.roxZoneRect,
            stationBays: floorplan.stationBays,
            isOfficialMap: false,
            trackDirection: record.trackDirection,
            trackWidthRatio: record.trackWidthRatio,
            roxZonePolygons: floorplan.roxZonePolygons,
            ancillaryZones: floorplan.ancillaryZones,
            hydrationPoints: floorplan.hydrationPoints,
            medicPoints: floorplan.medicPoints
        )
    }

    // MARK: - Exact Official Layout Compilation

    private static func compileExactLayout(
        record: VenueBlueprintRecord,
        exact: ExactLayoutRecord,
        safeTrack: Int,
        safeDistances: [Int],
        safeSightings: [Int],
        run1Laps: Double,
        standardRunLaps: Double,
        archetype: VenueArchetype
    ) -> HyroxVenue {
        let footprint = exact.hallFootprintPolygon.map(toPoint)
        let trackWaypoints = exact.outerTrackWaypoints.map(toPoint)
        let roxPolygons = exact.roxZonePolygons.map { $0.map(toPoint) }.filter { $0.count >= 3 }
        let roxRect = boundingRect(of: roxPolygons.flatMap { $0 })
            ?? VenueRect(x: 0.18, y: 0.44, width: 0.64, height: 0.12)

        let startTunnel = toPoint(exact.startTunnelPoint)
        let inArch = toPoint(exact.inArchPoint)
        let outArch = toPoint(exact.outArchPoint)
        let wallBallInArch = toPoint(exact.wallBallInArchPoint)
        let finishArch = toPoint(exact.finishArchPoint)

        let hydrationPoints = (exact.hydrationPoints ?? []).map(toPoint)
        let primaryHydration = hydrationPoints.first ?? roxRect.center
        let medicPoints = (exact.medicPoints ?? []).map(toPoint)

        let ancillaryZones: [VenueAncillaryZone] = (exact.ancillaryZones ?? []).enumerated().map { idx, item in
            VenueAncillaryZone(
                id: "\(record.id)-anc-\(idx)-\(item.kind.rawValue)",
                kind: item.kind,
                label: item.label,
                polygon: item.polygon.map(toPoint)
            )
        }

        let bays: [StationBayLayout] = exact.stationBays
            .sorted { $0.stationNumber < $1.stationNumber }
            .map { bay in
                let rect = toRect(bay.rect)
                let poly = (bay.polygon ?? []).map(toPoint)
                return StationBayLayout(
                    stationNumber: bay.stationNumber,
                    kind: bay.kind,
                    rect: rect,
                    entryPoint: toPoint(bay.entryPoint),
                    exitPoint: toPoint(bay.exitPoint),
                    motionStyle: bay.motionStyle,
                    polygon: poly,
                    headingDegrees: bay.headingDegrees ?? -90,
                    pathIn: (bay.pathIn ?? []).map(toPoint),
                    pathOut: (bay.pathOut ?? []).map(toPoint)
                )
            }

        let hallZones = buildExactHallZones(
            venueId: record.id,
            zoneLabels: record.zoneLabels,
            footprint: footprint
        )

        return HyroxVenue(
            id: record.id,
            code: record.code,
            defaultName: record.defaultName,
            venueHallName: record.venueHallName,
            cityKeywords: record.cityKeywords,
            countryCode: record.countryCode,
            region: record.region,
            archetype: archetype,
            topology: record.topology,
            hallWidthMeters: max(record.hallWidthMeters, 60),
            hallDepthMeters: max(record.hallDepthMeters, 40),
            trackLengthMeters: safeTrack,
            run1Laps: run1Laps,
            standardRunLaps: standardRunLaps,
            roxZoneTransitMeters: max(record.roxZoneTransitMeters, 20),
            cornersPerLap: max(trackWaypoints.count, 4),
            hallFootprintPolygon: footprint,
            hallZones: hallZones,
            runDistancesMeters: safeDistances,
            inArchSightings: safeSightings,
            outerTrackWaypoints: trackWaypoints,
            startTunnelPoint: startTunnel,
            inArchPoint: inArch,
            outArchPoint: outArch,
            wallBallInArchPoint: wallBallInArch,
            finishArchPoint: finishArch,
            hydrationPoint: primaryHydration,
            roxZoneRect: roxRect,
            stationBays: bays,
            isOfficialMap: record.isOfficialMap || true,
            trackDirection: record.trackDirection,
            trackWidthRatio: record.trackWidthRatio,
            roxZonePolygons: roxPolygons,
            ancillaryZones: ancillaryZones,
            hydrationPoints: hydrationPoints.isEmpty ? [primaryHydration] : hydrationPoints,
            medicPoints: medicPoints
        )
    }

    private static func buildExactHallZones(
        venueId: String,
        zoneLabels: [String],
        footprint: [VenuePoint]
    ) -> [VenueZoneDivision] {
        let bounds = boundingRect(of: footprint) ?? VenueRect(x: 0.04, y: 0.06, width: 0.92, height: 0.88)
        let padX = min(0.02, bounds.width * 0.04)
        let padY = min(0.02, bounds.height * 0.04)
        let inner = VenueRect(
            x: max(0.0, bounds.minX + padX),
            y: max(0.0, bounds.minY + padY),
            width: max(0.05, bounds.width - padX * 2.0),
            height: max(0.05, bounds.height - padY * 2.0)
        )

        let cleaned = zoneLabels
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let labels = cleaned.count >= 2 ? Array(cleaned.prefix(4)) : ["HALL 1", "HALL 2", "HALL 3", "HALL 4"]
        let count = labels.count
        let sliceW = inner.width / Double(count)

        return (0..<count).map { idx in
            let rect = VenueRect(
                x: inner.minX + Double(idx) * sliceW,
                y: inner.minY,
                width: sliceW,
                height: inner.height
            )
            return VenueZoneDivision(id: "\(venueId)-z\(idx + 1)", label: labels[idx], rect: rect)
        }
    }

    private static func toPoint(_ coords: [Double]) -> VenuePoint {
        guard coords.count >= 2 else {
            return VenuePoint(x: 0.5, y: 0.5)
        }
        return VenuePoint(x: coords[0], y: coords[1])
    }

    private static func toRect(_ coords: [Double]) -> VenueRect {
        guard coords.count >= 4 else {
            return VenueRect(x: 0.2, y: 0.2, width: 0.1, height: 0.1)
        }
        return VenueRect(
            x: coords[0],
            y: coords[1],
            width: max(coords[2], 0.005),
            height: max(coords[3], 0.005)
        )
    }

    private static func boundingRect(of points: [VenuePoint]) -> VenueRect? {
        guard let first = points.first else { return nil }
        var minX = first.x
        var maxX = first.x
        var minY = first.y
        var maxY = first.y
        for p in points.dropFirst() {
            minX = min(minX, p.x)
            maxX = max(maxX, p.x)
            minY = min(minY, p.y)
            maxY = max(maxY, p.y)
        }
        return VenueRect(
            x: min(max(minX, 0.0), 1.0),
            y: min(max(minY, 0.0), 1.0),
            width: max(min(maxX, 1.0) - max(minX, 0.0), 0.01),
            height: max(min(maxY, 1.0) - max(minY, 0.0), 0.01)
        )
    }

    // MARK: - Decoding & Helpers

    private static func decodeRecords(from data: Data) throws -> [VenueBlueprintRecord] {
        let decoder = JSONDecoder()
        do {
            return try decoder.decode(VenueBlueprintDataset.self, from: data).venues
        } catch {
            if let array = try? decoder.decode([VenueBlueprintRecord].self, from: data) {
                return array
            }
            throw error
        }
    }

    private static func bundledGlobalVenuesURL() -> URL? {
        let bundle = Bundle.module
        if let url = bundle.url(forResource: "venues_global", withExtension: "json", subdirectory: "Venues")
            ?? bundle.url(forResource: "venues_global", withExtension: "json", subdirectory: "Resources/Venues")
            ?? bundle.url(forResource: "venues_global", withExtension: "json") {
            return url
        }
        #if DEBUG && !os(watchOS)
        let sourceURL = URL(fileURLWithPath: #filePath)
        let candidate = sourceURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources/Venues/venues_global.json")
        if FileManager.default.fileExists(atPath: candidate.path) {
            return candidate
        }
        #endif
        return nil
    }

    static func roundedLaps(distanceMeters: Int, trackLengthMeters: Int) -> Double {
        let raw = Double(distanceMeters) / Double(max(trackLengthMeters, 1))
        return max((raw * 10.0).rounded() / 10.0, 0.5)
    }

    private static func normalizedDistances(_ raw: [Int]) -> [Int] {
        guard raw.count == 8 else {
            return Array(repeating: 1000, count: 8)
        }
        return raw.map { max($0, 100) }
    }

    private static func normalizedSightings(
        _ raw: [Int],
        distances: [Int],
        trackLengthMeters: Int
    ) -> [Int] {
        if raw.count == 8 {
            return raw.map { max($0, 1) }
        }
        return distances.map { dist in
            max(Int(ceil(Double(dist) / Double(max(trackLengthMeters, 1)))), 1)
        }
    }

    static func archetype(for topology: VenueTopology, trackLengthMeters: Int) -> VenueArchetype {
        switch topology {
        case .singleLapBoulevard:
            return .singleLapMega
        case .ovalStadium:
            return .ovalStadium
        case .domeAnnexHybrid:
            return .domeHybrid
        case .curvedHangarApron:
            return .curvedHangar
        case .cruciformNave:
            return .cruciformHall
        case .narrowPier:
            return .narrowPier
        case .multiHallTruss, .columnedSteppedHall, .waterfrontFan, .chicaneMultiHall, .skyDomeSplit, .compactVault4Lap:
            return trackLengthMeters >= 900 ? .singleLapMega : .multiLapConvention
        }
    }

    /// Deterministic FNV-1a 64-bit hash so layout variations are identical across launches and devices.
    private static func stableHash(_ string: String) -> UInt64 {
        var hash: UInt64 = 14_695_981_039_346_656_037
        for byte in string.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1_099_511_628_211
        }
        return hash
    }

    // MARK: - Floorplan Compilation

    private struct CompiledFloorplan {
        let cornersPerLap: Int
        let hallFootprintPolygon: [VenuePoint]
        let hallZones: [VenueZoneDivision]
        let outerTrackWaypoints: [VenuePoint]
        let startTunnelPoint: VenuePoint
        let inArchPoint: VenuePoint
        let outArchPoint: VenuePoint
        let wallBallInArchPoint: VenuePoint
        let finishArchPoint: VenuePoint
        let hydrationPoint: VenuePoint
        let roxZoneRect: VenueRect
        let stationBays: [StationBayLayout]
        var roxZonePolygons: [[VenuePoint]] = []
        var ancillaryZones: [VenueAncillaryZone] = []
        var hydrationPoints: [VenuePoint] = []
        var medicPoints: [VenuePoint] = []
    }

    private static func compileFloorplan(
        topology: VenueTopology,
        venueId: String,
        zoneLabels: [String],
        hallWidthMeters: Int,
        hallDepthMeters: Int
    ) -> CompiledFloorplan {
        let rawPlan: CompiledFloorplan
        switch topology {
        case .ovalStadium:
            rawPlan = buildOvalStadium(venueId: venueId, zoneLabels: zoneLabels)
        case .domeAnnexHybrid:
            rawPlan = buildDomeAnnexHybrid(venueId: venueId, zoneLabels: zoneLabels)
        case .singleLapBoulevard:
            rawPlan = buildSingleLapBoulevard(venueId: venueId, zoneLabels: zoneLabels)
        case .compactVault4Lap:
            rawPlan = buildCompactVault4Lap(venueId: venueId, zoneLabels: zoneLabels)
        case .curvedHangarApron:
            rawPlan = buildCurvedHangarApron(venueId: venueId, zoneLabels: zoneLabels)
        case .cruciformNave:
            rawPlan = buildCruciformNave(venueId: venueId, zoneLabels: zoneLabels)
        case .narrowPier:
            rawPlan = buildNarrowPier(venueId: venueId, zoneLabels: zoneLabels)
        case .waterfrontFan:
            rawPlan = buildWaterfrontFan(venueId: venueId, zoneLabels: zoneLabels)
        case .chicaneMultiHall:
            rawPlan = buildChicaneMultiHall(venueId: venueId, zoneLabels: zoneLabels)
        case .skyDomeSplit:
            rawPlan = buildSkyDomeSplit(venueId: venueId, zoneLabels: zoneLabels)
        case .columnedSteppedHall:
            rawPlan = buildColumnedSteppedHall(venueId: venueId, zoneLabels: zoneLabels)
        case .multiHallTruss:
            let variant = Int(stableHash(venueId) % 3)
            rawPlan = buildMultiHallTruss(variant: variant, venueId: venueId, zoneLabels: zoneLabels)
        }

        let scale = aspectScale(
            for: topology,
            hallWidthMeters: hallWidthMeters,
            hallDepthMeters: hallDepthMeters
        )
        return applyAspectScale(rawPlan, scaleX: scale.x, scaleY: scale.y)
    }

    private static func aspectScale(
        for topology: VenueTopology,
        hallWidthMeters: Int,
        hallDepthMeters: Int
    ) -> (x: Double, y: Double) {
        let aspect = Double(max(hallWidthMeters, 60)) / Double(max(hallDepthMeters, 40))
        switch topology {
        case .multiHallTruss, .skyDomeSplit, .columnedSteppedHall, .chicaneMultiHall,
             .singleLapBoulevard, .compactVault4Lap, .waterfrontFan:
            if aspect > 1.85 {
                let scaleY = min(1.0, max(0.76, 1.85 / aspect))
                return (1.0, scaleY)
            } else if aspect < 1.55 {
                let scaleX = min(1.0, max(0.78, aspect / 1.55))
                return (scaleX, 1.0)
            }
            return (1.0, 1.0)
        case .ovalStadium, .domeAnnexHybrid, .cruciformNave, .curvedHangarApron, .narrowPier:
            return (1.0, 1.0)
        }
    }

    private static func scalePoint(_ p: VenuePoint, scaleX: Double, scaleY: Double) -> VenuePoint {
        VenuePoint(
            x: 0.5 + (p.x - 0.5) * scaleX,
            y: 0.5 + (p.y - 0.5) * scaleY
        )
    }

    private static func scaleRect(_ r: VenueRect, scaleX: Double, scaleY: Double) -> VenueRect {
        VenueRect(
            x: 0.5 + (r.x - 0.5) * scaleX,
            y: 0.5 + (r.y - 0.5) * scaleY,
            width: r.width * scaleX,
            height: r.height * scaleY
        )
    }

    private static func applyAspectScale(
        _ plan: CompiledFloorplan,
        scaleX: Double,
        scaleY: Double
    ) -> CompiledFloorplan {
        guard abs(scaleX - 1.0) > 1e-4 || abs(scaleY - 1.0) > 1e-4 else {
            return plan
        }
        return CompiledFloorplan(
            cornersPerLap: plan.cornersPerLap,
            hallFootprintPolygon: plan.hallFootprintPolygon.map { scalePoint($0, scaleX: scaleX, scaleY: scaleY) },
            hallZones: plan.hallZones.map {
                VenueZoneDivision(id: $0.id, label: $0.label, rect: scaleRect($0.rect, scaleX: scaleX, scaleY: scaleY))
            },
            outerTrackWaypoints: plan.outerTrackWaypoints.map { scalePoint($0, scaleX: scaleX, scaleY: scaleY) },
            startTunnelPoint: scalePoint(plan.startTunnelPoint, scaleX: scaleX, scaleY: scaleY),
            inArchPoint: scalePoint(plan.inArchPoint, scaleX: scaleX, scaleY: scaleY),
            outArchPoint: scalePoint(plan.outArchPoint, scaleX: scaleX, scaleY: scaleY),
            wallBallInArchPoint: scalePoint(plan.wallBallInArchPoint, scaleX: scaleX, scaleY: scaleY),
            finishArchPoint: scalePoint(plan.finishArchPoint, scaleX: scaleX, scaleY: scaleY),
            hydrationPoint: scalePoint(plan.hydrationPoint, scaleX: scaleX, scaleY: scaleY),
            roxZoneRect: scaleRect(plan.roxZoneRect, scaleX: scaleX, scaleY: scaleY),
            stationBays: plan.stationBays.map { bay in
                StationBayLayout(
                    stationNumber: bay.stationNumber,
                    kind: bay.kind,
                    rect: scaleRect(bay.rect, scaleX: scaleX, scaleY: scaleY),
                    entryPoint: scalePoint(bay.entryPoint, scaleX: scaleX, scaleY: scaleY),
                    exitPoint: scalePoint(bay.exitPoint, scaleX: scaleX, scaleY: scaleY),
                    motionStyle: bay.motionStyle,
                    polygon: bay.polygon.map { scalePoint($0, scaleX: scaleX, scaleY: scaleY) },
                    headingDegrees: bay.headingDegrees,
                    pathIn: bay.pathIn.map { scalePoint($0, scaleX: scaleX, scaleY: scaleY) },
                    pathOut: bay.pathOut.map { scalePoint($0, scaleX: scaleX, scaleY: scaleY) }
                )
            },
            roxZonePolygons: plan.roxZonePolygons.map { $0.map { scalePoint($0, scaleX: scaleX, scaleY: scaleY) } },
            ancillaryZones: plan.ancillaryZones.map {
                VenueAncillaryZone(
                    id: $0.id,
                    kind: $0.kind,
                    label: $0.label,
                    polygon: $0.polygon.map { scalePoint($0, scaleX: scaleX, scaleY: scaleY) }
                )
            },
            hydrationPoints: plan.hydrationPoints.map { scalePoint($0, scaleX: scaleX, scaleY: scaleY) },
            medicPoints: plan.medicPoints.map { scalePoint($0, scaleX: scaleX, scaleY: scaleY) }
        )
    }

    // MARK: - Estimated Floorplan Finalization (CCW Track + Paths + Ancillary Zones)

    private static func signedArea(_ polygon: [VenuePoint]) -> Double {
        guard polygon.count >= 3 else { return 0.0 }
        var area = 0.0
        for i in 0..<polygon.count {
            let a = polygon[i]
            let b = polygon[(i + 1) % polygon.count]
            area += a.x * b.y - b.x * a.y
        }
        return 0.5 * area
    }

    private static func ensureTrackDirection(
        _ waypoints: [VenuePoint],
        direction: VenueTrackDirection
    ) -> [VenuePoint] {
        let area = signedArea(waypoints)
        switch direction {
        case .counterClockwise:
            // Screen coordinates (top-left origin, +Y down) use negative signed area for CCW.
            return area > 0.0 ? waypoints.reversed() : waypoints
        case .clockwise:
            return area < 0.0 ? waypoints.reversed() : waypoints
        }
    }

    private static func boxPolygon(center: VenuePoint, halfW: Double, halfH: Double) -> [VenuePoint] {
        let minX = min(max(center.x - halfW, 0.02), 0.96)
        let maxX = min(max(center.x + halfW, minX + 0.01), 0.98)
        let minY = min(max(center.y - halfH, 0.02), 0.96)
        let maxY = min(max(center.y + halfH, minY + 0.01), 0.98)
        return [
            VenuePoint(x: minX, y: minY),
            VenuePoint(x: maxX, y: minY),
            VenuePoint(x: maxX, y: maxY),
            VenuePoint(x: minX, y: maxY)
        ]
    }

    private static func spinePoint(for point: VenuePoint, rox: VenueRect) -> VenuePoint {
        if rox.width >= rox.height {
            let pad = min(0.02, rox.width * 0.1)
            let x = min(max(point.x, rox.minX + pad), rox.maxX - pad)
            return VenuePoint(x: x, y: rox.center.y)
        } else {
            let pad = min(0.02, rox.height * 0.1)
            let y = min(max(point.y, rox.minY + pad), rox.maxY - pad)
            return VenuePoint(x: rox.center.x, y: y)
        }
    }

    private static func finalizeEstimatedFloorplan(
        _ plan: CompiledFloorplan,
        venueId: String,
        direction: VenueTrackDirection
    ) -> CompiledFloorplan {
        var updated = plan
        let orderedTrack = ensureTrackDirection(plan.outerTrackWaypoints, direction: direction)

        let rox = plan.roxZoneRect
        let roxPolygons = plan.roxZonePolygons.isEmpty
            ? [StationBayLayout.rectCorners(rox)]
            : plan.roxZonePolygons

        let enrichedBays: [StationBayLayout] = plan.stationBays.map { bay in
            let isWallBalls = bay.kind == .wallBalls
            let inGate = isWallBalls ? plan.wallBallInArchPoint : plan.inArchPoint
            let entrySpine = spinePoint(for: bay.entryPoint, rox: rox)
            let inSpine = spinePoint(for: inGate, rox: rox)
            let exitSpine = spinePoint(for: bay.exitPoint, rox: rox)
            let outSpine = spinePoint(for: plan.outArchPoint, rox: rox)

            let pathIn: [VenuePoint] = !bay.pathIn.isEmpty
                ? bay.pathIn
                : [inGate, inSpine, entrySpine, bay.entryPoint]

            let pathOut: [VenuePoint] = !bay.pathOut.isEmpty
                ? bay.pathOut
                : (isWallBalls
                    ? [bay.exitPoint, plan.finishArchPoint]
                    : [bay.exitPoint, exitSpine, outSpine, plan.outArchPoint])

            let dx = rox.center.x - bay.rect.center.x
            let dy = rox.center.y - bay.rect.center.y
            let heading = atan2(dy, dx) * 180.0 / .pi

            return StationBayLayout(
                stationNumber: bay.stationNumber,
                kind: bay.kind,
                rect: bay.rect,
                entryPoint: bay.entryPoint,
                exitPoint: bay.exitPoint,
                motionStyle: bay.motionStyle,
                polygon: bay.polygon,
                headingDegrees: heading.isFinite ? heading : -90,
                pathIn: pathIn,
                pathOut: pathOut
            )
        }

        let finishBoxCenter: VenuePoint
        if plan.finishArchPoint.y > 0.56 {
            finishBoxCenter = VenuePoint(
                x: min(max(plan.finishArchPoint.x, 0.10), 0.90),
                y: min(max(plan.finishArchPoint.y + 0.055, 0.12), 0.85)
            )
        } else {
            finishBoxCenter = VenuePoint(
                x: min(max(plan.finishArchPoint.x, 0.10), 0.90),
                y: min(max(plan.finishArchPoint.y - 0.055, 0.15), 0.85)
            )
        }
        let bridgeCenter = VenuePoint(
            x: 0.50,
            y: max(0.11, min(rox.minY - 0.04, 0.16))
        )

        let ancillary: [VenueAncillaryZone] = [
            VenueAncillaryZone(
                id: "\(venueId)-anc-start",
                kind: .startTunnel,
                label: "START TUNNEL",
                polygon: boxPolygon(center: plan.startTunnelPoint, halfW: 0.032, halfH: 0.025)
            ),
            VenueAncillaryZone(
                id: "\(venueId)-anc-in",
                kind: .inArch,
                label: "IN",
                polygon: boxPolygon(center: plan.inArchPoint, halfW: 0.016, halfH: 0.026)
            ),
            VenueAncillaryZone(
                id: "\(venueId)-anc-out",
                kind: .outArch,
                label: "OUT",
                polygon: boxPolygon(center: plan.outArchPoint, halfW: 0.016, halfH: 0.026)
            ),
            VenueAncillaryZone(
                id: "\(venueId)-anc-finish-arch",
                kind: .finishArch,
                label: "FINISH",
                polygon: boxPolygon(center: plan.finishArchPoint, halfW: 0.022, halfH: 0.022)
            ),
            VenueAncillaryZone(
                id: "\(venueId)-anc-finish-zone",
                kind: .finishZone,
                label: "RECOVERY ZONE",
                polygon: boxPolygon(center: finishBoxCenter, halfW: 0.048, halfH: 0.036)
            ),
            VenueAncillaryZone(
                id: "\(venueId)-anc-bridge",
                kind: .bridgeCrossing,
                label: "BRIDGE",
                polygon: boxPolygon(center: bridgeCenter, halfW: 0.045, halfH: 0.035)
            )
        ]

        let hydrationSecondary = VenuePoint(
            x: min(max(rox.minX + rox.width * 0.25, 0.05), 0.95),
            y: rox.center.y
        )
        let medicPoint = VenuePoint(
            x: min(max(plan.finishArchPoint.x - 0.04, 0.05), 0.95),
            y: min(max(plan.finishArchPoint.y, 0.05), 0.95)
        )

        updated = CompiledFloorplan(
            cornersPerLap: plan.cornersPerLap,
            hallFootprintPolygon: plan.hallFootprintPolygon,
            hallZones: plan.hallZones,
            outerTrackWaypoints: orderedTrack,
            startTunnelPoint: plan.startTunnelPoint,
            inArchPoint: plan.inArchPoint,
            outArchPoint: plan.outArchPoint,
            wallBallInArchPoint: plan.wallBallInArchPoint,
            finishArchPoint: plan.finishArchPoint,
            hydrationPoint: plan.hydrationPoint,
            roxZoneRect: plan.roxZoneRect,
            stationBays: enrichedBays,
            roxZonePolygons: roxPolygons,
            ancillaryZones: ancillary,
            hydrationPoints: [plan.hydrationPoint, hydrationSecondary],
            medicPoints: [medicPoint]
        )
        return updated
    }

    // MARK: - Geometry Building Helpers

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

    private static func makeBay(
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

    private static func ellipsePoints(
        cx: Double,
        cy: Double,
        rx: Double,
        ry: Double,
        count: Int,
        startAngle: Double = 0.0,
        endAngle: Double = 2.0 * .pi
    ) -> [VenuePoint] {
        (0..<count).map { i in
            let t = Double(i) / Double(count)
            let angle = startAngle + (endAngle - startAngle) * t
            return VenuePoint(x: cx + rx * cos(angle), y: cy + ry * sin(angle))
        }
    }

    private static func makeZones(
        venueId: String,
        labels: [String],
        fallbackLabels: [String],
        slots: [(suffix: String, rect: VenueRect)]
    ) -> [VenueZoneDivision] {
        let cleaned = labels
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let effective = cleaned.count >= 2 ? cleaned : fallbackLabels
        let targetCount = min(max(effective.count, 2), slots.count)
        return (0..<targetCount).map { idx in
            let slot = slots[idx]
            return VenueZoneDivision(
                id: "\(venueId)-\(slot.suffix)",
                label: effective[idx],
                rect: slot.rect
            )
        }
    }

    // MARK: - 1. Oval Stadium (Side-by-Side Infield + Same-Straight South Pit-Lane)

    private static func buildOvalStadium(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let kinds: [StationKind] = [
            .skiErg, .sledPush, .sledPull, .burpeeBroadJumps,
            .rowing, .farmersCarry, .sandbagLunges
        ]
        var bays: [StationBayLayout] = kinds.enumerated().map { idx, kind in
            let x = 0.20 + Double(idx) * 0.068
            return makeBay(
                idx + 1,
                kind,
                x: x,
                y: 0.36,
                w: 0.058,
                h: 0.24,
                entryOffset: (0.35, 1.0),
                exitOffset: (0.65, 1.0)
            )
        }
        bays.append(
            makeBay(
                8,
                .wallBalls,
                x: 0.69,
                y: 0.36,
                w: 0.10,
                h: 0.24,
                entryOffset: (0.40, 1.0),
                exitOffset: (0.50, 0.0)
            )
        )

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["NORTH STANDS", "INFIELD ROXZONE", "SOUTH BOWL"],
            slots: [
                ("north", VenueRect(x: 0.26, y: 0.08, width: 0.48, height: 0.10)),
                ("infield", VenueRect(x: 0.20, y: 0.25, width: 0.60, height: 0.52)),
                ("south", VenueRect(x: 0.26, y: 0.82, width: 0.48, height: 0.10)),
                ("concourse", VenueRect(x: 0.10, y: 0.34, width: 0.10, height: 0.32))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 4,
            hallFootprintPolygon: ellipsePoints(cx: 0.50, cy: 0.50, rx: 0.47, ry: 0.46, count: 24),
            hallZones: zones,
            outerTrackWaypoints: ellipsePoints(cx: 0.50, cy: 0.50, rx: 0.41, ry: 0.39, count: 20, startAngle: 0.0, endAngle: -2.0 * .pi),
            startTunnelPoint: VenuePoint(x: 0.18, y: 0.72),
            inArchPoint: VenuePoint(x: 0.30, y: 0.78),
            outArchPoint: VenuePoint(x: 0.70, y: 0.78),
            wallBallInArchPoint: VenuePoint(x: 0.30, y: 0.78),
            finishArchPoint: VenuePoint(x: 0.74, y: 0.27),
            hydrationPoint: VenuePoint(x: 0.50, y: 0.68),
            roxZoneRect: VenueRect(x: 0.22, y: 0.63, width: 0.56, height: 0.10),
            stationBays: bays
        )
    }

    // MARK: - 2. Dome + Hall Annex Hybrid (Same-Straight South Pit-Lane + Dome Finish)

    private static func buildDomeAnnexHybrid(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let annexKinds: [StationKind] = [.skiErg, .sledPush, .sledPull, .burpeeBroadJumps, .rowing]
        var bays: [StationBayLayout] = annexKinds.enumerated().map { idx, kind in
            let x = 0.51 + Double(idx) * 0.072
            return makeBay(
                idx + 1,
                kind,
                x: x,
                y: 0.32,
                w: 0.062,
                h: 0.26,
                entryOffset: (0.35, 1.0),
                exitOffset: (0.65, 1.0)
            )
        }
        bays.append(makeBay(6, .farmersCarry, x: 0.29, y: 0.34, w: 0.09, h: 0.24, entryOffset: (0.35, 1.0), exitOffset: (0.65, 1.0)))
        bays.append(makeBay(7, .sandbagLunges, x: 0.40, y: 0.34, w: 0.09, h: 0.24, entryOffset: (0.35, 1.0), exitOffset: (0.65, 1.0)))
        bays.append(makeBay(8, .wallBalls, x: 0.16, y: 0.34, w: 0.10, h: 0.24, entryOffset: (0.50, 1.0), exitOffset: (0.50, 0.0)))

        var footprint: [VenuePoint] = []
        for step in 0..<16 {
            let angleDeg = 60.0 + (240.0 * Double(step) / 15.0)
            let angle = angleDeg * .pi / 180.0
            footprint.append(VenuePoint(x: 0.30 + 0.27 * cos(angle), y: 0.50 + 0.44 * sin(angle)))
        }
        footprint.append(contentsOf: [
            VenuePoint(x: 0.48, y: 0.15),
            VenuePoint(x: 0.96, y: 0.15),
            VenuePoint(x: 0.96, y: 0.85),
            VenuePoint(x: 0.48, y: 0.85)
        ])

        var trackPoints: [VenuePoint] = []
        for angleDeg in [180.0, 204.0, 228.0, 252.0, 276.0, 300.0] {
            let angle = angleDeg * .pi / 180.0
            trackPoints.append(VenuePoint(x: 0.30 + 0.22 * cos(angle), y: 0.50 + 0.37 * sin(angle)))
        }
        trackPoints.append(contentsOf: [
            VenuePoint(x: 0.50, y: 0.19),
            VenuePoint(x: 0.88, y: 0.19),
            VenuePoint(x: 0.92, y: 0.26),
            VenuePoint(x: 0.92, y: 0.74),
            VenuePoint(x: 0.88, y: 0.81),
            VenuePoint(x: 0.50, y: 0.81)
        ])
        for angleDeg in [60.0, 84.0, 108.0, 132.0, 156.0] {
            let angle = angleDeg * .pi / 180.0
            trackPoints.append(VenuePoint(x: 0.30 + 0.22 * cos(angle), y: 0.50 + 0.37 * sin(angle)))
        }

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["THE DOME · FINISH", "ANNEX HALL A", "ANNEX HALL B"],
            slots: [
                ("dome", VenueRect(x: 0.11, y: 0.16, width: 0.35, height: 0.68)),
                ("annex-a", VenueRect(x: 0.48, y: 0.17, width: 0.23, height: 0.66)),
                ("annex-b", VenueRect(x: 0.71, y: 0.17, width: 0.23, height: 0.66)),
                ("rox", VenueRect(x: 0.18, y: 0.62, width: 0.68, height: 0.10))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 6,
            hallFootprintPolygon: footprint,
            hallZones: zones,
            outerTrackWaypoints: trackPoints,
            startTunnelPoint: VenuePoint(x: 0.15, y: 0.72),
            inArchPoint: VenuePoint(x: 0.28, y: 0.77),
            outArchPoint: VenuePoint(x: 0.82, y: 0.77),
            wallBallInArchPoint: VenuePoint(x: 0.28, y: 0.77),
            finishArchPoint: VenuePoint(x: 0.23, y: 0.24),
            hydrationPoint: VenuePoint(x: 0.52, y: 0.67),
            roxZoneRect: VenueRect(x: 0.18, y: 0.62, width: 0.68, height: 0.10),
            stationBays: bays
        )
    }

    // MARK: - 3. Single-Lap Boulevard (Side-by-Side 01..08 Above Roxzone)

    private static func buildSingleLapBoulevard(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let westKinds: [StationKind] = [.skiErg, .sledPush, .sledPull, .burpeeBroadJumps]
        let eastKinds: [StationKind] = [.rowing, .farmersCarry, .sandbagLunges, .wallBalls]

        var bays: [StationBayLayout] = []
        for (idx, kind) in westKinds.enumerated() {
            let x = 0.14 + Double(idx) * 0.080
            bays.append(makeBay(
                idx + 1,
                kind,
                x: x,
                y: 0.24,
                w: 0.070,
                h: 0.30,
                entryOffset: (0.35, 1.0),
                exitOffset: (0.65, 1.0)
            ))
        }
        for (idx, kind) in eastKinds.enumerated() {
            let x = 0.55 + Double(idx) * 0.080
            let isWB = kind == .wallBalls
            bays.append(makeBay(
                idx + 5,
                kind,
                x: x,
                y: 0.24,
                w: 0.070,
                h: 0.30,
                entryOffset: (0.35, 1.0),
                exitOffset: isWB ? (1.0, 0.70) : (0.65, 1.0)
            ))
        }

        let footprint: [VenuePoint] = [
            VenuePoint(x: 0.03, y: 0.10),
            VenuePoint(x: 0.45, y: 0.10),
            VenuePoint(x: 0.48, y: 0.14),
            VenuePoint(x: 0.52, y: 0.14),
            VenuePoint(x: 0.55, y: 0.10),
            VenuePoint(x: 0.97, y: 0.10),
            VenuePoint(x: 0.97, y: 0.90),
            VenuePoint(x: 0.55, y: 0.90),
            VenuePoint(x: 0.52, y: 0.86),
            VenuePoint(x: 0.48, y: 0.86),
            VenuePoint(x: 0.45, y: 0.90),
            VenuePoint(x: 0.03, y: 0.90)
        ]

        let track: [VenuePoint] = [
            VenuePoint(x: 0.06, y: 0.25),
            VenuePoint(x: 0.12, y: 0.14),
            VenuePoint(x: 0.44, y: 0.14),
            VenuePoint(x: 0.50, y: 0.18),
            VenuePoint(x: 0.56, y: 0.14),
            VenuePoint(x: 0.88, y: 0.14),
            VenuePoint(x: 0.94, y: 0.25),
            VenuePoint(x: 0.94, y: 0.75),
            VenuePoint(x: 0.88, y: 0.86),
            VenuePoint(x: 0.56, y: 0.86),
            VenuePoint(x: 0.50, y: 0.82),
            VenuePoint(x: 0.44, y: 0.86),
            VenuePoint(x: 0.12, y: 0.86),
            VenuePoint(x: 0.06, y: 0.75)
        ]

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["WEST HALLS", "CENTRAL BOULEVARD", "EAST HALLS"],
            slots: [
                ("west", VenueRect(x: 0.05, y: 0.12, width: 0.41, height: 0.76)),
                ("blvd", VenueRect(x: 0.46, y: 0.17, width: 0.08, height: 0.66)),
                ("east", VenueRect(x: 0.54, y: 0.12, width: 0.41, height: 0.76)),
                ("finish", VenueRect(x: 0.72, y: 0.58, width: 0.21, height: 0.26))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 4,
            hallFootprintPolygon: footprint,
            hallZones: zones,
            outerTrackWaypoints: track,
            startTunnelPoint: VenuePoint(x: 0.09, y: 0.72),
            inArchPoint: VenuePoint(x: 0.16, y: 0.74),
            outArchPoint: VenuePoint(x: 0.84, y: 0.74),
            wallBallInArchPoint: VenuePoint(x: 0.78, y: 0.66),
            finishArchPoint: VenuePoint(x: 0.90, y: 0.48),
            hydrationPoint: VenuePoint(x: 0.50, y: 0.64),
            roxZoneRect: VenueRect(x: 0.14, y: 0.58, width: 0.72, height: 0.12),
            stationBays: bays
        )
    }

    // MARK: - 4. Compact 4-Lap Vault (3-Zone Layout + Same-Straight South Pit-Lane)

    private static func buildCompactVault4Lap(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let bays: [StationBayLayout] = [
            makeBay(1, .skiErg, x: 0.15, y: 0.21, w: 0.17, h: 0.14, entryOffset: (1.0, 0.35), exitOffset: (1.0, 0.65)),
            makeBay(2, .sledPush, x: 0.15, y: 0.38, w: 0.17, h: 0.14, entryOffset: (1.0, 0.35), exitOffset: (1.0, 0.65)),
            makeBay(3, .sledPull, x: 0.15, y: 0.55, w: 0.17, h: 0.14, entryOffset: (1.0, 0.35), exitOffset: (1.0, 0.65)),
            makeBay(4, .burpeeBroadJumps, x: 0.40, y: 0.50, w: 0.20, h: 0.15, entryOffset: (0.35, 1.0), exitOffset: (0.65, 1.0)),
            makeBay(5, .rowing, x: 0.68, y: 0.21, w: 0.17, h: 0.14, entryOffset: (0.0, 0.35), exitOffset: (0.0, 0.65)),
            makeBay(6, .farmersCarry, x: 0.68, y: 0.38, w: 0.17, h: 0.14, entryOffset: (0.0, 0.35), exitOffset: (0.0, 0.65)),
            makeBay(7, .sandbagLunges, x: 0.68, y: 0.55, w: 0.17, h: 0.14, entryOffset: (0.0, 0.35), exitOffset: (0.0, 0.65)),
            makeBay(8, .wallBalls, x: 0.40, y: 0.26, w: 0.20, h: 0.15, entryOffset: (0.50, 1.0), exitOffset: (0.50, 0.0))
        ]

        let footprint: [VenuePoint] = [
            VenuePoint(x: 0.05, y: 0.22),
            VenuePoint(x: 0.14, y: 0.08),
            VenuePoint(x: 0.86, y: 0.08),
            VenuePoint(x: 0.95, y: 0.22),
            VenuePoint(x: 0.95, y: 0.78),
            VenuePoint(x: 0.86, y: 0.92),
            VenuePoint(x: 0.14, y: 0.92),
            VenuePoint(x: 0.05, y: 0.78)
        ]

        let track: [VenuePoint] = [
            VenuePoint(x: 0.09, y: 0.50),
            VenuePoint(x: 0.11, y: 0.24),
            VenuePoint(x: 0.18, y: 0.13),
            VenuePoint(x: 0.50, y: 0.12),
            VenuePoint(x: 0.82, y: 0.13),
            VenuePoint(x: 0.89, y: 0.24),
            VenuePoint(x: 0.91, y: 0.50),
            VenuePoint(x: 0.89, y: 0.76),
            VenuePoint(x: 0.82, y: 0.87),
            VenuePoint(x: 0.50, y: 0.88),
            VenuePoint(x: 0.18, y: 0.87),
            VenuePoint(x: 0.11, y: 0.76)
        ]

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["WEST GALLERY", "VAULT NAVE", "EAST FINISH COURT"],
            slots: [
                ("west", VenueRect(x: 0.09, y: 0.14, width: 0.21, height: 0.72)),
                ("nave", VenueRect(x: 0.30, y: 0.14, width: 0.40, height: 0.72)),
                ("east", VenueRect(x: 0.70, y: 0.14, width: 0.21, height: 0.72)),
                ("rox", VenueRect(x: 0.24, y: 0.72, width: 0.52, height: 0.09))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 4,
            hallFootprintPolygon: footprint,
            hallZones: zones,
            outerTrackWaypoints: track,
            startTunnelPoint: VenuePoint(x: 0.14, y: 0.80),
            inArchPoint: VenuePoint(x: 0.28, y: 0.83),
            outArchPoint: VenuePoint(x: 0.72, y: 0.83),
            wallBallInArchPoint: VenuePoint(x: 0.28, y: 0.83),
            finishArchPoint: VenuePoint(x: 0.50, y: 0.20),
            hydrationPoint: VenuePoint(x: 0.50, y: 0.76),
            roxZoneRect: VenueRect(x: 0.24, y: 0.72, width: 0.52, height: 0.09),
            stationBays: bays
        )
    }

    // MARK: - 5. Curved Hangar + Apron (Side-by-Side 01..07 + Apron Wall Balls)

    private static func buildCurvedHangarApron(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let hangarKinds: [StationKind] = [
            .skiErg, .sledPush, .sledPull, .burpeeBroadJumps,
            .rowing, .farmersCarry, .sandbagLunges
        ]
        var bays: [StationBayLayout] = hangarKinds.enumerated().map { idx, kind in
            let x = 0.15 + Double(idx) * 0.100
            return makeBay(
                idx + 1,
                kind,
                x: x,
                y: 0.26,
                w: 0.088,
                h: 0.23,
                entryOffset: (0.35, 1.0),
                exitOffset: (0.65, 1.0)
            )
        }
        bays.append(
            makeBay(8, .wallBalls, x: 0.71, y: 0.76, w: 0.13, h: 0.13, entryOffset: (0.35, 0.0), exitOffset: (1.0, 0.55))
        )

        let footprint: [VenuePoint] = [
            VenuePoint(x: 0.04, y: 0.30),
            VenuePoint(x: 0.18, y: 0.15),
            VenuePoint(x: 0.36, y: 0.08),
            VenuePoint(x: 0.55, y: 0.06),
            VenuePoint(x: 0.74, y: 0.10),
            VenuePoint(x: 0.90, y: 0.18),
            VenuePoint(x: 0.96, y: 0.28),
            VenuePoint(x: 0.96, y: 0.92),
            VenuePoint(x: 0.68, y: 0.92),
            VenuePoint(x: 0.65, y: 0.78),
            VenuePoint(x: 0.04, y: 0.78)
        ]

        let track: [VenuePoint] = [
            VenuePoint(x: 0.08, y: 0.50),
            VenuePoint(x: 0.09, y: 0.32),
            VenuePoint(x: 0.21, y: 0.19),
            VenuePoint(x: 0.38, y: 0.12),
            VenuePoint(x: 0.55, y: 0.10),
            VenuePoint(x: 0.72, y: 0.14),
            VenuePoint(x: 0.87, y: 0.22),
            VenuePoint(x: 0.92, y: 0.34),
            VenuePoint(x: 0.92, y: 0.68),
            VenuePoint(x: 0.84, y: 0.73),
            VenuePoint(x: 0.16, y: 0.73),
            VenuePoint(x: 0.08, y: 0.66)
        ]

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["WEST HANGAR", "CENTRAL HANGAR", "EAST APRON"],
            slots: [
                ("west", VenueRect(x: 0.07, y: 0.24, width: 0.25, height: 0.50)),
                ("mid", VenueRect(x: 0.32, y: 0.12, width: 0.26, height: 0.62)),
                ("east", VenueRect(x: 0.58, y: 0.14, width: 0.34, height: 0.60)),
                ("apron", VenueRect(x: 0.68, y: 0.74, width: 0.26, height: 0.16))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 6,
            hallFootprintPolygon: footprint,
            hallZones: zones,
            outerTrackWaypoints: track,
            startTunnelPoint: VenuePoint(x: 0.12, y: 0.68),
            inArchPoint: VenuePoint(x: 0.18, y: 0.67),
            outArchPoint: VenuePoint(x: 0.82, y: 0.67),
            wallBallInArchPoint: VenuePoint(x: 0.76, y: 0.71),
            finishArchPoint: VenuePoint(x: 0.91, y: 0.86),
            hydrationPoint: VenuePoint(x: 0.49, y: 0.58),
            roxZoneRect: VenueRect(x: 0.15, y: 0.52, width: 0.69, height: 0.12),
            stationBays: bays
        )
    }

    // MARK: - 6. Cruciform Nave

    private static func buildCruciformNave(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let bays: [StationBayLayout] = [
            makeBay(1, .skiErg, x: 0.16, y: 0.34, w: 0.16, h: 0.09, entryOffset: (0.45, 1.0), exitOffset: (0.75, 1.0)),
            makeBay(2, .sledPush, x: 0.41, y: 0.16, w: 0.085, h: 0.25, entryOffset: (0.35, 1.0), exitOffset: (0.65, 1.0)),
            makeBay(3, .sledPull, x: 0.505, y: 0.16, w: 0.085, h: 0.25, entryOffset: (0.35, 1.0), exitOffset: (0.65, 1.0)),
            makeBay(4, .burpeeBroadJumps, x: 0.68, y: 0.34, w: 0.16, h: 0.09, entryOffset: (0.25, 1.0), exitOffset: (0.55, 1.0)),
            makeBay(5, .rowing, x: 0.16, y: 0.57, w: 0.16, h: 0.09, entryOffset: (0.45, 0.0), exitOffset: (0.75, 0.0)),
            makeBay(6, .farmersCarry, x: 0.41, y: 0.59, w: 0.085, h: 0.25, entryOffset: (0.35, 0.0), exitOffset: (0.65, 0.0)),
            makeBay(7, .sandbagLunges, x: 0.505, y: 0.59, w: 0.085, h: 0.25, entryOffset: (0.35, 0.0), exitOffset: (0.65, 0.0)),
            makeBay(8, .wallBalls, x: 0.68, y: 0.57, w: 0.16, h: 0.09, entryOffset: (0.50, 0.0), exitOffset: (1.0, 0.50))
        ]

        let footprint: [VenuePoint] = [
            VenuePoint(x: 0.04, y: 0.28),
            VenuePoint(x: 0.34, y: 0.28),
            VenuePoint(x: 0.34, y: 0.05),
            VenuePoint(x: 0.66, y: 0.05),
            VenuePoint(x: 0.66, y: 0.28),
            VenuePoint(x: 0.96, y: 0.28),
            VenuePoint(x: 0.96, y: 0.72),
            VenuePoint(x: 0.66, y: 0.72),
            VenuePoint(x: 0.66, y: 0.95),
            VenuePoint(x: 0.34, y: 0.95),
            VenuePoint(x: 0.34, y: 0.72),
            VenuePoint(x: 0.04, y: 0.72)
        ]

        let track: [VenuePoint] = [
            VenuePoint(x: 0.08, y: 0.50),
            VenuePoint(x: 0.08, y: 0.32),
            VenuePoint(x: 0.38, y: 0.32),
            VenuePoint(x: 0.38, y: 0.10),
            VenuePoint(x: 0.62, y: 0.10),
            VenuePoint(x: 0.62, y: 0.32),
            VenuePoint(x: 0.92, y: 0.32),
            VenuePoint(x: 0.92, y: 0.68),
            VenuePoint(x: 0.62, y: 0.68),
            VenuePoint(x: 0.62, y: 0.90),
            VenuePoint(x: 0.38, y: 0.90),
            VenuePoint(x: 0.38, y: 0.68),
            VenuePoint(x: 0.08, y: 0.68)
        ]

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["WEST NAVE", "NORTH TRANSEPT", "SOUTH TRANSEPT", "EAST NAVE · FINISH"],
            slots: [
                ("west", VenueRect(x: 0.06, y: 0.30, width: 0.28, height: 0.40)),
                ("north", VenueRect(x: 0.36, y: 0.07, width: 0.28, height: 0.21)),
                ("south", VenueRect(x: 0.36, y: 0.72, width: 0.28, height: 0.21)),
                ("east", VenueRect(x: 0.66, y: 0.30, width: 0.28, height: 0.40))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 8,
            hallFootprintPolygon: footprint,
            hallZones: zones,
            outerTrackWaypoints: track,
            startTunnelPoint: VenuePoint(x: 0.11, y: 0.65),
            inArchPoint: VenuePoint(x: 0.12, y: 0.38),
            outArchPoint: VenuePoint(x: 0.12, y: 0.60),
            wallBallInArchPoint: VenuePoint(x: 0.12, y: 0.38),
            finishArchPoint: VenuePoint(x: 0.89, y: 0.62),
            hydrationPoint: VenuePoint(x: 0.50, y: 0.50),
            roxZoneRect: VenueRect(x: 0.16, y: 0.45, width: 0.68, height: 0.10),
            stationBays: bays
        )
    }

    // MARK: - 7. Narrow Pier (Side-by-Side 01..08 Linear Pier Spine, Same-Straight Top Pit-Lane)

    private static func buildNarrowPier(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let bays: [StationBayLayout] = StationKind.standardOrder.enumerated().map { index, kind in
            let x = 0.12 + Double(index) * 0.094
            let isWB = kind == .wallBalls
            return makeBay(
                index + 1,
                kind,
                x: x,
                y: 0.50,
                w: 0.082,
                h: 0.24,
                entryOffset: (0.35, 0.0),
                exitOffset: isWB ? (1.0, 0.50) : (0.65, 0.0)
            )
        }

        let footprint: [VenuePoint] = [
            VenuePoint(x: 0.03, y: 0.10),
            VenuePoint(x: 0.92, y: 0.10),
            VenuePoint(x: 0.97, y: 0.28),
            VenuePoint(x: 0.97, y: 0.72),
            VenuePoint(x: 0.92, y: 0.90),
            VenuePoint(x: 0.03, y: 0.90)
        ]

        let track: [VenuePoint] = [
            VenuePoint(x: 0.06, y: 0.50),
            VenuePoint(x: 0.07, y: 0.24),
            VenuePoint(x: 0.12, y: 0.14),
            VenuePoint(x: 0.50, y: 0.14),
            VenuePoint(x: 0.88, y: 0.14),
            VenuePoint(x: 0.93, y: 0.30),
            VenuePoint(x: 0.94, y: 0.50),
            VenuePoint(x: 0.93, y: 0.70),
            VenuePoint(x: 0.88, y: 0.86),
            VenuePoint(x: 0.50, y: 0.86),
            VenuePoint(x: 0.12, y: 0.86),
            VenuePoint(x: 0.07, y: 0.76)
        ]

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["PIER HALL WEST", "PIER HALL EAST", "PIER HEAD"],
            slots: [
                ("west", VenueRect(x: 0.05, y: 0.12, width: 0.43, height: 0.76)),
                ("east", VenueRect(x: 0.48, y: 0.12, width: 0.34, height: 0.76)),
                ("head", VenueRect(x: 0.82, y: 0.14, width: 0.13, height: 0.72)),
                ("rox", VenueRect(x: 0.12, y: 0.24, width: 0.76, height: 0.18))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 4,
            hallFootprintPolygon: footprint,
            hallZones: zones,
            outerTrackWaypoints: track,
            startTunnelPoint: VenuePoint(x: 0.09, y: 0.64),
            inArchPoint: VenuePoint(x: 0.82, y: 0.20),
            outArchPoint: VenuePoint(x: 0.18, y: 0.20),
            wallBallInArchPoint: VenuePoint(x: 0.82, y: 0.20),
            finishArchPoint: VenuePoint(x: 0.90, y: 0.62),
            hydrationPoint: VenuePoint(x: 0.50, y: 0.33),
            roxZoneRect: VenueRect(x: 0.12, y: 0.24, width: 0.76, height: 0.18),
            stationBays: bays
        )
    }

    // MARK: - 8. Waterfront Fan (Side-by-Side 01..08 Along Curved Harborfront)

    private static func buildWaterfrontFan(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let bays: [StationBayLayout] = StationKind.standardOrder.enumerated().map { index, kind in
            let x = 0.14 + Double(index) * 0.090
            let isWB = kind == .wallBalls
            return makeBay(
                index + 1,
                kind,
                x: x,
                y: 0.27,
                w: 0.078,
                h: 0.28,
                entryOffset: (0.35, 1.0),
                exitOffset: isWB ? (1.0, 0.70) : (0.65, 1.0)
            )
        }

        var footprint: [VenuePoint] = []
        for i in 0..<10 {
            let t = Double(i) / 9.0
            let x = 0.04 + 0.92 * t
            let arch = sin(t * .pi)
            let y = 0.24 - 0.19 * arch
            footprint.append(VenuePoint(x: x, y: y))
        }
        footprint.append(contentsOf: [
            VenuePoint(x: 0.96, y: 0.91),
            VenuePoint(x: 0.04, y: 0.91)
        ])

        let track: [VenuePoint] = [
            VenuePoint(x: 0.08, y: 0.54),
            VenuePoint(x: 0.08, y: 0.27),
            VenuePoint(x: 0.20, y: 0.16),
            VenuePoint(x: 0.36, y: 0.10),
            VenuePoint(x: 0.50, y: 0.09),
            VenuePoint(x: 0.64, y: 0.10),
            VenuePoint(x: 0.80, y: 0.16),
            VenuePoint(x: 0.92, y: 0.27),
            VenuePoint(x: 0.92, y: 0.82),
            VenuePoint(x: 0.84, y: 0.88),
            VenuePoint(x: 0.16, y: 0.88),
            VenuePoint(x: 0.08, y: 0.82)
        ]

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["HALL A", "HALL B", "HALL C", "HALL D · HARBOR"],
            slots: [
                ("a", VenueRect(x: 0.06, y: 0.20, width: 0.22, height: 0.69)),
                ("b", VenueRect(x: 0.28, y: 0.12, width: 0.22, height: 0.77)),
                ("c", VenueRect(x: 0.50, y: 0.12, width: 0.22, height: 0.77)),
                ("d", VenueRect(x: 0.72, y: 0.20, width: 0.22, height: 0.69))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 6,
            hallFootprintPolygon: footprint,
            hallZones: zones,
            outerTrackWaypoints: track,
            startTunnelPoint: VenuePoint(x: 0.11, y: 0.74),
            inArchPoint: VenuePoint(x: 0.17, y: 0.73),
            outArchPoint: VenuePoint(x: 0.83, y: 0.73),
            wallBallInArchPoint: VenuePoint(x: 0.79, y: 0.64),
            finishArchPoint: VenuePoint(x: 0.89, y: 0.48),
            hydrationPoint: VenuePoint(x: 0.48, y: 0.64),
            roxZoneRect: VenueRect(x: 0.14, y: 0.58, width: 0.72, height: 0.13),
            stationBays: bays
        )
    }

    // MARK: - 9. Chicane Multi-Hall (Interconnected 3-Hall Complex + Same-Straight South Pit-Lane)

    private static func buildChicaneMultiHall(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let kinds: [StationKind] = [
            .skiErg, .sledPush, .sledPull, .burpeeBroadJumps,
            .rowing, .farmersCarry, .sandbagLunges
        ]
        var bays: [StationBayLayout] = []
        for (idx, kind) in kinds.enumerated() {
            // 01..05 in West/Central Halls (x: 0.14..0.58), 06..07 across hall throat in East Hall (x: 0.65..0.78)
            let x = idx < 5 ? (0.14 + Double(idx) * 0.088) : (0.65 + Double(idx - 5) * 0.068)
            let w = idx < 5 ? 0.076 : 0.058
            bays.append(makeBay(
                idx + 1,
                kind,
                x: x,
                y: 0.43,
                w: w,
                h: 0.25,
                entryOffset: (0.35, 1.0),
                exitOffset: (0.65, 1.0)
            ))
        }
        bays.append(makeBay(8, .wallBalls, x: 0.79, y: 0.43, w: 0.09, h: 0.25, entryOffset: (0.40, 1.0), exitOffset: (0.50, 0.0)))

        let footprint: [VenuePoint] = [
            VenuePoint(x: 0.04, y: 0.08),
            VenuePoint(x: 0.60, y: 0.08),
            VenuePoint(x: 0.62, y: 0.105),
            VenuePoint(x: 0.65, y: 0.105),
            VenuePoint(x: 0.67, y: 0.08),
            VenuePoint(x: 0.96, y: 0.08),
            VenuePoint(x: 0.96, y: 0.92),
            VenuePoint(x: 0.67, y: 0.92),
            VenuePoint(x: 0.65, y: 0.895),
            VenuePoint(x: 0.62, y: 0.895),
            VenuePoint(x: 0.60, y: 0.92),
            VenuePoint(x: 0.04, y: 0.92)
        ]

        let track: [VenuePoint] = [
            VenuePoint(x: 0.86, y: 0.87),
            VenuePoint(x: 0.92, y: 0.82),
            VenuePoint(x: 0.92, y: 0.17),
            VenuePoint(x: 0.86, y: 0.13),
            VenuePoint(x: 0.67, y: 0.13),
            VenuePoint(x: 0.635, y: 0.15),
            VenuePoint(x: 0.60, y: 0.13),
            VenuePoint(x: 0.14, y: 0.13),
            VenuePoint(x: 0.08, y: 0.17),
            VenuePoint(x: 0.08, y: 0.82),
            VenuePoint(x: 0.14, y: 0.87),
            VenuePoint(x: 0.60, y: 0.87),
            VenuePoint(x: 0.635, y: 0.85),
            VenuePoint(x: 0.67, y: 0.87)
        ]

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["WEST HALL", "CENTRAL HALL", "EAST HALL", "EXPO STAGE"],
            slots: [
                ("h1", VenueRect(x: 0.06, y: 0.10, width: 0.27, height: 0.80)),
                ("h2", VenueRect(x: 0.33, y: 0.10, width: 0.28, height: 0.80)),
                ("h3", VenueRect(x: 0.63, y: 0.10, width: 0.16, height: 0.80)),
                ("h4", VenueRect(x: 0.79, y: 0.10, width: 0.15, height: 0.80))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 6,
            hallFootprintPolygon: footprint,
            hallZones: zones,
            outerTrackWaypoints: track,
            startTunnelPoint: VenuePoint(x: 0.11, y: 0.82),
            inArchPoint: VenuePoint(x: 0.22, y: 0.82),
            outArchPoint: VenuePoint(x: 0.80, y: 0.82),
            wallBallInArchPoint: VenuePoint(x: 0.22, y: 0.82),
            finishArchPoint: VenuePoint(x: 0.835, y: 0.30),
            hydrationPoint: VenuePoint(x: 0.50, y: 0.76),
            roxZoneRect: VenueRect(x: 0.16, y: 0.71, width: 0.68, height: 0.10),
            stationBays: bays
        )
    }

    // MARK: - 10. Sky-Dome Split (Clean 3-Bay Mega-Hall + Top Parallel Pit-Lane)

    private static func buildSkyDomeSplit(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let kinds: [StationKind] = [
            .skiErg, .sledPush, .sledPull, .burpeeBroadJumps,
            .rowing, .farmersCarry, .sandbagLunges
        ]
        var bays: [StationBayLayout] = kinds.enumerated().map { idx, kind in
            let x = 0.14 + Double(idx) * 0.086
            return makeBay(
                idx + 1,
                kind,
                x: x,
                y: 0.33,
                w: 0.074,
                h: 0.25,
                entryOffset: (0.35, 0.0),
                exitOffset: (0.65, 0.0)
            )
        }
        bays.append(makeBay(8, .wallBalls, x: 0.76, y: 0.33, w: 0.11, h: 0.22, entryOffset: (0.40, 0.0), exitOffset: (0.50, 1.0)))

        let footprint: [VenuePoint] = [
            VenuePoint(x: 0.04, y: 0.08),
            VenuePoint(x: 0.96, y: 0.08),
            VenuePoint(x: 0.96, y: 0.92),
            VenuePoint(x: 0.04, y: 0.92)
        ]

        let track: [VenuePoint] = [
            VenuePoint(x: 0.86, y: 0.13),
            VenuePoint(x: 0.14, y: 0.13),
            VenuePoint(x: 0.09, y: 0.18),
            VenuePoint(x: 0.09, y: 0.82),
            VenuePoint(x: 0.14, y: 0.87),
            VenuePoint(x: 0.86, y: 0.87),
            VenuePoint(x: 0.91, y: 0.82),
            VenuePoint(x: 0.91, y: 0.18)
        ]

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["SKY DOME WEST", "CENTRAL BAY", "SKY DOME EAST"],
            slots: [
                ("west", VenueRect(x: 0.06, y: 0.10, width: 0.29, height: 0.80)),
                ("mid", VenueRect(x: 0.35, y: 0.10, width: 0.30, height: 0.80)),
                ("east", VenueRect(x: 0.65, y: 0.10, width: 0.29, height: 0.80)),
                ("finish", VenueRect(x: 0.66, y: 0.56, width: 0.24, height: 0.26))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 4,
            hallFootprintPolygon: footprint,
            hallZones: zones,
            outerTrackWaypoints: track,
            startTunnelPoint: VenuePoint(x: 0.12, y: 0.80),
            inArchPoint: VenuePoint(x: 0.74, y: 0.18),
            outArchPoint: VenuePoint(x: 0.24, y: 0.18),
            wallBallInArchPoint: VenuePoint(x: 0.74, y: 0.18),
            finishArchPoint: VenuePoint(x: 0.815, y: 0.63),
            hydrationPoint: VenuePoint(x: 0.50, y: 0.25),
            roxZoneRect: VenueRect(x: 0.17, y: 0.20, width: 0.66, height: 0.10),
            stationBays: bays
        )
    }

    // MARK: - 11. Columned Stepped Hall (Clean Rectangular Gallery + Bottom Pit-Lane + Top-Center Finish)

    private static func buildColumnedSteppedHall(venueId: String, zoneLabels: [String]) -> CompiledFloorplan {
        let kinds: [StationKind] = [
            .skiErg, .sledPush, .sledPull, .burpeeBroadJumps,
            .rowing, .farmersCarry, .sandbagLunges
        ]
        var bays: [StationBayLayout] = kinds.enumerated().map { idx, kind in
            let x = 0.14 + Double(idx) * 0.086
            return makeBay(
                idx + 1,
                kind,
                x: x,
                y: 0.44,
                w: 0.074,
                h: 0.25,
                entryOffset: (0.35, 1.0),
                exitOffset: (0.65, 1.0)
            )
        }
        let wbExit = VenuePoint(x: 0.81, y: 0.38)
        let finishPt = VenuePoint(x: 0.54, y: 0.25)
        bays.append(
            StationBayLayout(
                stationNumber: 8,
                kind: .wallBalls,
                rect: VenueRect(x: 0.76, y: 0.38, width: 0.10, height: 0.31),
                entryPoint: VenuePoint(x: 0.795, y: 0.69),
                exitPoint: wbExit,
                motionStyle: .targetRig,
                pathOut: [wbExit, VenuePoint(x: 0.81, y: 0.25), finishPt]
            )
        )

        let footprint: [VenuePoint] = [
            VenuePoint(x: 0.04, y: 0.08),
            VenuePoint(x: 0.96, y: 0.08),
            VenuePoint(x: 0.96, y: 0.92),
            VenuePoint(x: 0.04, y: 0.92)
        ]

        let track: [VenuePoint] = [
            VenuePoint(x: 0.86, y: 0.87),
            VenuePoint(x: 0.92, y: 0.82),
            VenuePoint(x: 0.92, y: 0.17),
            VenuePoint(x: 0.86, y: 0.13),
            VenuePoint(x: 0.14, y: 0.13),
            VenuePoint(x: 0.08, y: 0.17),
            VenuePoint(x: 0.08, y: 0.82),
            VenuePoint(x: 0.14, y: 0.87)
        ]

        let zones = makeZones(
            venueId: venueId,
            labels: zoneLabels,
            fallbackLabels: ["WEST HALL", "CENTRAL GALLERY", "EAST HALL"],
            slots: [
                ("west", VenueRect(x: 0.06, y: 0.10, width: 0.29, height: 0.80)),
                ("mid", VenueRect(x: 0.35, y: 0.10, width: 0.30, height: 0.80)),
                ("east", VenueRect(x: 0.65, y: 0.10, width: 0.29, height: 0.80)),
                ("stage", VenueRect(x: 0.38, y: 0.16, width: 0.30, height: 0.18))
            ]
        )

        return CompiledFloorplan(
            cornersPerLap: 4,
            hallFootprintPolygon: footprint,
            hallZones: zones,
            outerTrackWaypoints: track,
            startTunnelPoint: VenuePoint(x: 0.11, y: 0.82),
            inArchPoint: VenuePoint(x: 0.22, y: 0.82),
            outArchPoint: VenuePoint(x: 0.80, y: 0.82),
            wallBallInArchPoint: VenuePoint(x: 0.22, y: 0.82),
            finishArchPoint: finishPt,
            hydrationPoint: VenuePoint(x: 0.50, y: 0.76),
            roxZoneRect: VenueRect(x: 0.16, y: 0.71, width: 0.68, height: 0.10),
            stationBays: bays
        )
    }

    // MARK: - 12. Multi-Hall Truss (3 Realistic Deterministic Variants)

    private static func buildMultiHallTruss(
        variant: Int,
        venueId: String,
        zoneLabels: [String]
    ) -> CompiledFloorplan {
        switch variant {
        case 1:
            // Variant 1: 3-Zone Layout (Left 01..03, Center 04 & 08, Right 05..07) + Same-Straight South Pit-Lane
            let bays: [StationBayLayout] = [
                makeBay(1, .skiErg, x: 0.14, y: 0.20, w: 0.17, h: 0.14, entryOffset: (1.0, 0.35), exitOffset: (1.0, 0.65)),
                makeBay(2, .sledPush, x: 0.14, y: 0.37, w: 0.17, h: 0.14, entryOffset: (1.0, 0.35), exitOffset: (1.0, 0.65)),
                makeBay(3, .sledPull, x: 0.14, y: 0.54, w: 0.17, h: 0.14, entryOffset: (1.0, 0.35), exitOffset: (1.0, 0.65)),
                makeBay(4, .burpeeBroadJumps, x: 0.39, y: 0.50, w: 0.22, h: 0.15, entryOffset: (0.35, 1.0), exitOffset: (0.65, 1.0)),
                makeBay(5, .rowing, x: 0.69, y: 0.20, w: 0.17, h: 0.14, entryOffset: (0.0, 0.35), exitOffset: (0.0, 0.65)),
                makeBay(6, .farmersCarry, x: 0.69, y: 0.37, w: 0.17, h: 0.14, entryOffset: (0.0, 0.35), exitOffset: (0.0, 0.65)),
                makeBay(7, .sandbagLunges, x: 0.69, y: 0.54, w: 0.17, h: 0.14, entryOffset: (0.0, 0.35), exitOffset: (0.0, 0.65)),
                makeBay(8, .wallBalls, x: 0.39, y: 0.24, w: 0.22, h: 0.15, entryOffset: (0.50, 1.0), exitOffset: (0.50, 0.0))
            ]

            let footprint: [VenuePoint] = [
                VenuePoint(x: 0.04, y: 0.08),
                VenuePoint(x: 0.96, y: 0.08),
                VenuePoint(x: 0.96, y: 0.90),
                VenuePoint(x: 0.04, y: 0.90)
            ]

            let track: [VenuePoint] = [
                VenuePoint(x: 0.91, y: 0.50),
                VenuePoint(x: 0.91, y: 0.16),
                VenuePoint(x: 0.84, y: 0.12),
                VenuePoint(x: 0.16, y: 0.12),
                VenuePoint(x: 0.09, y: 0.16),
                VenuePoint(x: 0.09, y: 0.81),
                VenuePoint(x: 0.16, y: 0.85),
                VenuePoint(x: 0.84, y: 0.85),
                VenuePoint(x: 0.91, y: 0.81)
            ]

            let zones = makeZones(
                venueId: venueId,
                labels: zoneLabels,
                fallbackLabels: ["EAST HALL", "CENTRAL STAGE", "WEST HALL", "SOUTH ROXZONE"],
                slots: [
                    ("h1", VenueRect(x: 0.67, y: 0.10, width: 0.27, height: 0.78)),
                    ("h2", VenueRect(x: 0.33, y: 0.10, width: 0.34, height: 0.78)),
                    ("h3", VenueRect(x: 0.06, y: 0.10, width: 0.27, height: 0.78)),
                    ("stage", VenueRect(x: 0.24, y: 0.70, width: 0.52, height: 0.10))
                ]
            )

            return CompiledFloorplan(
                cornersPerLap: 4,
                hallFootprintPolygon: footprint,
                hallZones: zones,
                outerTrackWaypoints: track,
                startTunnelPoint: VenuePoint(x: 0.12, y: 0.78),
                inArchPoint: VenuePoint(x: 0.28, y: 0.81),
                outArchPoint: VenuePoint(x: 0.72, y: 0.81),
                wallBallInArchPoint: VenuePoint(x: 0.28, y: 0.81),
                finishArchPoint: VenuePoint(x: 0.50, y: 0.18),
                hydrationPoint: VenuePoint(x: 0.50, y: 0.75),
                roxZoneRect: VenueRect(x: 0.24, y: 0.70, width: 0.52, height: 0.10),
                stationBays: bays
            )

        case 2:
            // Variant 2: Side-by-Side Staggered 01..08 Above Bottom Roxzone
            let bays: [StationBayLayout] = StationKind.standardOrder.enumerated().map { idx, kind in
                let x = 0.15 + Double(idx) * 0.088
                let y = idx.isMultiple(of: 2) ? 0.24 : 0.28
                let isWB = kind == .wallBalls
                return makeBay(
                    idx + 1,
                    kind,
                    x: x,
                    y: y,
                    w: 0.076,
                    h: 0.32,
                    entryOffset: (0.35, 1.0),
                    exitOffset: isWB ? (0.85, 1.0) : (0.65, 1.0)
                )
            }

            let footprint: [VenuePoint] = [
                VenuePoint(x: 0.04, y: 0.07),
                VenuePoint(x: 0.96, y: 0.07),
                VenuePoint(x: 0.96, y: 0.74),
                VenuePoint(x: 0.87, y: 0.93),
                VenuePoint(x: 0.04, y: 0.93)
            ]

            let track: [VenuePoint] = [
                VenuePoint(x: 0.09, y: 0.50),
                VenuePoint(x: 0.09, y: 0.15),
                VenuePoint(x: 0.16, y: 0.10),
                VenuePoint(x: 0.50, y: 0.10),
                VenuePoint(x: 0.85, y: 0.10),
                VenuePoint(x: 0.92, y: 0.16),
                VenuePoint(x: 0.92, y: 0.71),
                VenuePoint(x: 0.84, y: 0.89),
                VenuePoint(x: 0.50, y: 0.89),
                VenuePoint(x: 0.16, y: 0.89),
                VenuePoint(x: 0.09, y: 0.83)
            ]

            let zones = makeZones(
                venueId: venueId,
                labels: zoneLabels,
                fallbackLabels: ["HALL 1", "HALL 2", "HALL 3 · FINISH", "CONCOURSE"],
                slots: [
                    ("h1", VenueRect(x: 0.06, y: 0.09, width: 0.29, height: 0.82)),
                    ("h2", VenueRect(x: 0.35, y: 0.09, width: 0.30, height: 0.82)),
                    ("h3", VenueRect(x: 0.65, y: 0.09, width: 0.29, height: 0.74)),
                    ("foyer", VenueRect(x: 0.08, y: 0.63, width: 0.76, height: 0.14))
                ]
            )

            return CompiledFloorplan(
                cornersPerLap: 5,
                hallFootprintPolygon: footprint,
                hallZones: zones,
                outerTrackWaypoints: track,
                startTunnelPoint: VenuePoint(x: 0.13, y: 0.82),
                inArchPoint: VenuePoint(x: 0.20, y: 0.79),
                outArchPoint: VenuePoint(x: 0.83, y: 0.79),
                wallBallInArchPoint: VenuePoint(x: 0.76, y: 0.66),
                finishArchPoint: VenuePoint(x: 0.84, y: 0.83),
                hydrationPoint: VenuePoint(x: 0.50, y: 0.69),
                roxZoneRect: VenueRect(x: 0.15, y: 0.63, width: 0.68, height: 0.13),
                stationBays: bays
            )

        default:
            // Variant 0: Side-by-Side 01..08 Above Bottom Roxzone (KINTEX-inspired multi-hall layout)
            let bays: [StationBayLayout] = StationKind.standardOrder.enumerated().map { idx, kind in
                let x = 0.14 + Double(idx) * 0.090
                let isWB = kind == .wallBalls
                return makeBay(
                    idx + 1,
                    kind,
                    x: x,
                    y: 0.28,
                    w: 0.078,
                    h: 0.35,
                    entryOffset: (0.35, 1.0),
                    exitOffset: isWB ? (1.0, 0.55) : (0.65, 1.0)
                )
            }

            let footprint: [VenuePoint] = [
                VenuePoint(x: 0.04, y: 0.10),
                VenuePoint(x: 0.08, y: 0.05),
                VenuePoint(x: 0.93, y: 0.05),
                VenuePoint(x: 0.97, y: 0.10),
                VenuePoint(x: 0.97, y: 0.90),
                VenuePoint(x: 0.93, y: 0.95),
                VenuePoint(x: 0.08, y: 0.95),
                VenuePoint(x: 0.04, y: 0.90)
            ]

            let track: [VenuePoint] = [
                VenuePoint(x: 0.09, y: 0.36),
                VenuePoint(x: 0.09, y: 0.16),
                VenuePoint(x: 0.16, y: 0.10),
                VenuePoint(x: 0.50, y: 0.10),
                VenuePoint(x: 0.85, y: 0.10),
                VenuePoint(x: 0.91, y: 0.16),
                VenuePoint(x: 0.91, y: 0.50),
                VenuePoint(x: 0.91, y: 0.84),
                VenuePoint(x: 0.85, y: 0.90),
                VenuePoint(x: 0.50, y: 0.90),
                VenuePoint(x: 0.16, y: 0.90),
                VenuePoint(x: 0.09, y: 0.84),
                VenuePoint(x: 0.09, y: 0.64)
            ]

            let zones = makeZones(
                venueId: venueId,
                labels: zoneLabels,
                fallbackLabels: ["HALL 1", "HALL 2", "HALL 3", "HALL 4 · FINISH"],
                slots: [
                    ("h1", VenueRect(x: 0.06, y: 0.08, width: 0.21, height: 0.84)),
                    ("h2", VenueRect(x: 0.27, y: 0.08, width: 0.23, height: 0.84)),
                    ("h3", VenueRect(x: 0.50, y: 0.08, width: 0.23, height: 0.84)),
                    ("h4", VenueRect(x: 0.73, y: 0.08, width: 0.22, height: 0.84))
                ]
            )

            return CompiledFloorplan(
                cornersPerLap: 4,
                hallFootprintPolygon: footprint,
                hallZones: zones,
                outerTrackWaypoints: track,
                startTunnelPoint: VenuePoint(x: 0.11, y: 0.84),
                inArchPoint: VenuePoint(x: 0.19, y: 0.82),
                outArchPoint: VenuePoint(x: 0.84, y: 0.82),
                wallBallInArchPoint: VenuePoint(x: 0.78, y: 0.68),
                finishArchPoint: VenuePoint(x: 0.89, y: 0.48),
                hydrationPoint: VenuePoint(x: 0.50, y: 0.72),
                roxZoneRect: VenueRect(x: 0.14, y: 0.66, width: 0.72, height: 0.13),
                stationBays: bays
            )
        }
    }
}
