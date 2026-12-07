//
//  VenueSimulationEngine.swift
//  HyroxCore
//
//  Created by bbdyno on 12/7/26.
//

import Foundation

/// A single timed segment inside a venue spatial simulation timeline.
public struct VenueSegmentSpan: Identifiable, Hashable, Sendable {
    public let id: Int
    public let segmentIndex: Int
    public let type: SegmentType
    public let stationKind: StationKind?
    public let stationNumber: Int?
    public let runIndex: Int?
    public let isEnteringStation: Bool
    public let relatedStationKind: StationKind?
    public let startTime: TimeInterval
    public let endTime: TimeInterval
    public var duration: TimeInterval { endTime - startTime }
    public let goalDuration: TimeInterval?
    public let plannedDistanceMeters: Int?
    public let requiredArchSighting: Int?
    public let displayTitle: String

    public init(
        segmentIndex: Int,
        type: SegmentType,
        stationKind: StationKind?,
        stationNumber: Int?,
        runIndex: Int?,
        isEnteringStation: Bool,
        relatedStationKind: StationKind?,
        startTime: TimeInterval,
        endTime: TimeInterval,
        goalDuration: TimeInterval?,
        displayTitle: String,
        plannedDistanceMeters: Int? = nil,
        requiredArchSighting: Int? = nil
    ) {
        self.id = segmentIndex
        self.segmentIndex = segmentIndex
        self.type = type
        self.stationKind = stationKind
        self.stationNumber = stationNumber
        self.runIndex = runIndex
        self.isEnteringStation = isEnteringStation
        self.relatedStationKind = relatedStationKind
        self.startTime = startTime
        self.endTime = endTime
        self.goalDuration = goalDuration
        self.plannedDistanceMeters = plannedDistanceMeters
        self.requiredArchSighting = requiredArchSighting
        self.displayTitle = displayTitle
    }
}

/// Per-run split breakdown reflecting real venue track length, run distance, and arch sightings.
public struct VenueRunSplitRow: Identifiable, Hashable, Sendable {
    public let runIndex: Int
    public var id: Int { runIndex }
    public let distanceMeters: Int
    public let laps: Double
    public let archSighting: Int
    public let usesWallBallArch: Bool
    public let targetDuration: TimeInterval
    public let perLapDuration: TimeInterval

    public init(
        runIndex: Int,
        distanceMeters: Int,
        laps: Double,
        archSighting: Int,
        usesWallBallArch: Bool,
        targetDuration: TimeInterval,
        perLapDuration: TimeInterval
    ) {
        self.runIndex = runIndex
        self.distanceMeters = distanceMeters
        self.laps = laps
        self.archSighting = archSighting
        self.usesWallBallArch = usesWallBallArch
        self.targetDuration = targetDuration
        self.perLapDuration = perLapDuration
    }
}

/// Instantaneous spatial and race-state snapshot sampled from a `VenueSimulationPlan`.
public struct VenueSimulationSnapshot: Hashable, Sendable {
    public let elapsedSeconds: TimeInterval
    public let totalSeconds: TimeInterval
    public let overallProgress: Double
    public let isFinished: Bool
    public let activeSpan: VenueSegmentSpan
    public let segmentElapsedSeconds: TimeInterval
    public let segmentProgress: Double
    public let athletePosition: VenuePoint
    public let headingRadians: Double
    public let trailPoints: [VenuePoint]
    public let currentRunLap: Int?
    public let totalRunLaps: Double?
    public let inArchPassesBeforeEntry: Int?
    public let perLapTargetSeconds: TimeInterval?
    public let highlightedArch: VenueArchKind?
    public let completedStationNumbers: Set<Int>
    public let completedRunCount: Int

    public init(
        elapsedSeconds: TimeInterval,
        totalSeconds: TimeInterval,
        overallProgress: Double,
        isFinished: Bool,
        activeSpan: VenueSegmentSpan,
        segmentElapsedSeconds: TimeInterval,
        segmentProgress: Double,
        athletePosition: VenuePoint,
        headingRadians: Double,
        trailPoints: [VenuePoint],
        currentRunLap: Int?,
        totalRunLaps: Double?,
        inArchPassesBeforeEntry: Int?,
        perLapTargetSeconds: TimeInterval?,
        highlightedArch: VenueArchKind?,
        completedStationNumbers: Set<Int>,
        completedRunCount: Int
    ) {
        self.elapsedSeconds = elapsedSeconds
        self.totalSeconds = totalSeconds
        self.overallProgress = overallProgress
        self.isFinished = isFinished
        self.activeSpan = activeSpan
        self.segmentElapsedSeconds = segmentElapsedSeconds
        self.segmentProgress = segmentProgress
        self.athletePosition = athletePosition
        self.headingRadians = headingRadians
        self.trailPoints = trailPoints
        self.currentRunLap = currentRunLap
        self.totalRunLaps = totalRunLaps
        self.inArchPassesBeforeEntry = inArchPassesBeforeEntry
        self.perLapTargetSeconds = perLapTargetSeconds
        self.highlightedArch = highlightedArch
        self.completedStationNumbers = completedStationNumbers
        self.completedRunCount = completedRunCount
    }
}

/// Deterministic timeline and 2D spatial trajectory engine for a `HyroxVenue`.
public struct VenueSimulationPlan: Hashable, Sendable {
    public let venue: HyroxVenue
    public let title: String
    public let division: HyroxDivision?
    public let isReplay: Bool
    public let spans: [VenueSegmentSpan]
    public let totalDuration: TimeInterval

    public init(
        venue: HyroxVenue,
        title: String,
        division: HyroxDivision?,
        isReplay: Bool,
        spans: [VenueSegmentSpan],
        totalDuration: TimeInterval
    ) {
        self.venue = venue
        self.title = title
        self.division = division
        self.isReplay = isReplay
        self.spans = spans
        self.totalDuration = totalDuration
    }

    // MARK: - Builders

    /// Builds a simulation plan from a `WorkoutTemplate`, optionally scaling segment durations to `customTotalGoalSeconds`.
    public static func make(
        venue: HyroxVenue,
        template: WorkoutTemplate,
        customTotalGoalSeconds: TimeInterval? = nil
    ) -> VenueSimulationPlan {
        let shouldWeightRuns = template.isStandardHyroxCourse
        var runCounter = 0
        var baseTotal: TimeInterval = 0.0

        let descriptors: [RawSegmentDescriptor] = template.segments.map { segment in
            let fallback = WorkoutSegment.defaultGoalDurationSeconds(
                for: segment.type,
                distanceMeters: segment.distanceMeters
            )
            let baseDuration = max(segment.goalDurationSeconds ?? fallback, 1.0)
            baseTotal += baseDuration

            let weightedDuration: TimeInterval
            if segment.type == .run {
                runCounter += 1
                if shouldWeightRuns {
                    let meters = Double(venue.runDistanceMeters(forRunIndex: runCounter))
                    weightedDuration = max(baseDuration * (meters / 1000.0), 1.0)
                } else {
                    weightedDuration = baseDuration
                }
            } else {
                weightedDuration = baseDuration
            }

            return RawSegmentDescriptor(
                type: segment.type,
                stationKind: segment.stationKind,
                duration: weightedDuration,
                goalDuration: segment.goalDurationSeconds ?? fallback,
                plannedDistanceMeters: segment.distanceMeters.map { Int($0.rounded()) }
            )
        }

        let targetTotal: TimeInterval
        if let customTotalGoalSeconds, customTotalGoalSeconds > 0 {
            targetTotal = customTotalGoalSeconds
        } else {
            targetTotal = baseTotal
        }

        let weightedTotal = descriptors.reduce(0.0) { $0 + $1.duration }
        let scale = weightedTotal > 0 ? (targetTotal / weightedTotal) : 1.0

        let spans = buildSpans(
            from: descriptors,
            venue: venue,
            scale: scale,
            targetTotalOverride: targetTotal > 0 ? targetTotal : nil
        )
        let total = spans.last?.endTime ?? 0.0

        return VenueSimulationPlan(
            venue: venue,
            title: template.name,
            division: template.division,
            isReplay: false,
            spans: spans,
            totalDuration: total
        )
    }

    /// Builds a replay simulation plan from recorded `CompletedWorkout` segment active durations.
    public static func makeReplay(
        venue: HyroxVenue,
        workout: CompletedWorkout
    ) -> VenueSimulationPlan {
        let reconstructedSegments = workout.reconstructedTemplate.segments

        let descriptors: [RawSegmentDescriptor] = workout.segments.enumerated().map { index, record in
            let stationKind: StationKind?
            if record.type == .station {
                if reconstructedSegments.indices.contains(index),
                   let resolved = reconstructedSegments[index].stationKind {
                    stationKind = resolved
                } else if let name = workout.resolvedStationDisplayName(for: record) {
                    stationKind = StationKind.standardOrder.first { $0.displayName == name }
                        ?? .custom(name: name)
                } else {
                    stationKind = nil
                }
            } else {
                stationKind = nil
            }

            return RawSegmentDescriptor(
                type: record.type,
                stationKind: stationKind,
                duration: max(record.activeDuration, 1.0),
                goalDuration: record.goalDurationSeconds,
                plannedDistanceMeters: record.plannedDistanceMeters.map { Int($0.rounded()) }
            )
        }

        let spans = buildSpans(from: descriptors, venue: venue, scale: 1.0, targetTotalOverride: nil)
        let total = spans.last?.endTime ?? 0.0

        return VenueSimulationPlan(
            venue: venue,
            title: workout.templateName,
            division: workout.division,
            isReplay: true,
            spans: spans,
            totalDuration: total
        )
    }

    /// Returns per-run split details for all run spans in this plan.
    public var runSplitRows: [VenueRunSplitRow] {
        spans
            .filter { $0.type == .run }
            .compactMap { span in
                guard let runIndex = span.runIndex else { return nil }
                let distance = span.plannedDistanceMeters ?? venue.runDistanceMeters(forRunIndex: runIndex)
                let laps = venue.lapCount(forRunIndex: runIndex)
                let sighting = span.requiredArchSighting ?? venue.inArchSighting(forRunIndex: runIndex)
                let perLap = venue.targetLapDuration(forRunDuration: span.duration, runIndex: runIndex)
                return VenueRunSplitRow(
                    runIndex: runIndex,
                    distanceMeters: distance,
                    laps: laps,
                    archSighting: sighting,
                    usesWallBallArch: venue.usesWallBallArch(forRunIndex: runIndex),
                    targetDuration: span.duration,
                    perLapDuration: perLap
                )
            }
    }

    // MARK: - Snapshot Query

    /// Samples the simulation state at `elapsedSeconds` (clamped to `0...totalDuration`).
    public func snapshot(at elapsedSeconds: TimeInterval) -> VenueSimulationSnapshot {
        guard !spans.isEmpty else {
            let fallbackSpan = VenueSegmentSpan(
                segmentIndex: 0,
                type: .run,
                stationKind: nil,
                stationNumber: nil,
                runIndex: 1,
                isEnteringStation: false,
                relatedStationKind: nil,
                startTime: 0,
                endTime: 0,
                goalDuration: nil,
                displayTitle: "RUN 1"
            )
            let startPos = venue.startTunnelPoint.clampedToArena()
            return VenueSimulationSnapshot(
                elapsedSeconds: 0,
                totalSeconds: 0,
                overallProgress: 1.0,
                isFinished: true,
                activeSpan: fallbackSpan,
                segmentElapsedSeconds: 0,
                segmentProgress: 1.0,
                athletePosition: startPos,
                headingRadians: 0,
                trailPoints: [startPos],
                currentRunLap: nil,
                totalRunLaps: nil,
                inArchPassesBeforeEntry: nil,
                perLapTargetSeconds: nil,
                highlightedArch: .finishArch,
                completedStationNumbers: [],
                completedRunCount: 0
            )
        }

        let clampedElapsed = min(max(elapsedSeconds, 0.0), totalDuration)
        let isFinished = totalDuration > 0 ? (clampedElapsed >= totalDuration) : true
        let overallProgress = totalDuration > 0 ? min(max(clampedElapsed / totalDuration, 0.0), 1.0) : 1.0

        let activeSpan: VenueSegmentSpan
        if isFinished {
            activeSpan = spans[spans.count - 1]
        } else {
            activeSpan = spans.first { clampedElapsed < $0.endTime } ?? spans[spans.count - 1]
        }

        let segmentElapsed: TimeInterval
        let segmentProgress: Double
        if isFinished {
            segmentElapsed = activeSpan.duration
            segmentProgress = 1.0
        } else {
            segmentElapsed = max(clampedElapsed - activeSpan.startTime, 0.0)
            segmentProgress = activeSpan.duration > 0
                ? min(max(segmentElapsed / activeSpan.duration, 0.0), 1.0)
                : 1.0
        }

        let trackGeometry = TrackLoopGeometry(waypoints: venue.outerTrackWaypoints)
        let position = positionAt(
            elapsed: clampedElapsed,
            isFinished: isFinished,
            activeSpan: activeSpan,
            segmentProgress: segmentProgress,
            trackGeometry: trackGeometry
        )

        let heading = computeHeading(
            at: clampedElapsed,
            isFinished: isFinished,
            currentPosition: position,
            trackGeometry: trackGeometry
        )

        let trail = computeTrail(
            upTo: clampedElapsed,
            currentPosition: position,
            trackGeometry: trackGeometry
        )

        let currentRunLap: Int?
        let totalRunLaps: Double?
        let inArchPassesBeforeEntry: Int?
        let perLapTargetSeconds: TimeInterval?

        if activeSpan.type == .run && !isFinished {
            let runIdx = activeSpan.runIndex ?? 1
            let laps = venue.lapCount(forRunIndex: runIdx)
            let maxLap = max(Int(ceil(laps)), 1)
            currentRunLap = min(max(Int(floor(segmentProgress * laps)) + 1, 1), maxLap)
            totalRunLaps = laps
            inArchPassesBeforeEntry = venue.inArchPassesBeforeEntry(forRunIndex: runIdx)
            perLapTargetSeconds = venue.targetLapDuration(forRunDuration: activeSpan.duration, runIndex: runIdx)
        } else {
            currentRunLap = nil
            totalRunLaps = nil
            inArchPassesBeforeEntry = nil
            perLapTargetSeconds = nil
        }

        let highlightedArch = resolveHighlightedArch(
            isFinished: isFinished,
            activeSpan: activeSpan,
            segmentProgress: segmentProgress
        )

        let completedStations: Set<Int>
        let completedRuns: Int
        if isFinished {
            completedStations = Set(spans.compactMap(\.stationNumber))
            completedRuns = spans.filter { $0.type == .run }.count
        } else {
            let priorSpans = spans.prefix { $0.segmentIndex < activeSpan.segmentIndex }
            completedStations = Set(priorSpans.compactMap(\.stationNumber))
            completedRuns = priorSpans.filter { $0.type == .run }.count
        }

        return VenueSimulationSnapshot(
            elapsedSeconds: clampedElapsed,
            totalSeconds: totalDuration,
            overallProgress: overallProgress,
            isFinished: isFinished,
            activeSpan: activeSpan,
            segmentElapsedSeconds: segmentElapsed,
            segmentProgress: segmentProgress,
            athletePosition: position,
            headingRadians: heading,
            trailPoints: trail,
            currentRunLap: currentRunLap,
            totalRunLaps: totalRunLaps,
            inArchPassesBeforeEntry: inArchPassesBeforeEntry,
            perLapTargetSeconds: perLapTargetSeconds,
            highlightedArch: highlightedArch,
            completedStationNumbers: completedStations,
            completedRunCount: completedRuns
        )
    }

    // MARK: - Span Construction

    private struct RawSegmentDescriptor {
        let type: SegmentType
        let stationKind: StationKind?
        let duration: TimeInterval
        let goalDuration: TimeInterval?
        let plannedDistanceMeters: Int?
    }

    private static func buildSpans(
        from descriptors: [RawSegmentDescriptor],
        venue: HyroxVenue,
        scale: Double,
        targetTotalOverride: TimeInterval?
    ) -> [VenueSegmentSpan] {
        var spans: [VenueSegmentSpan] = []
        spans.reserveCapacity(descriptors.count)

        var currentTime: TimeInterval = 0
        var runCounter = 0
        var stationOrdinal = 0

        for (index, descriptor) in descriptors.enumerated() {
            let isLast = index == descriptors.count - 1
            let scaledDuration = max(descriptor.duration * scale, 0.001)
            let startTime = currentTime
            let endTime: TimeInterval
            if isLast, let targetTotalOverride, targetTotalOverride > startTime {
                endTime = targetTotalOverride
            } else {
                endTime = startTime + scaledDuration
            }

            let runIndex: Int?
            let stationNumber: Int?
            let isEnteringStation: Bool
            let relatedStationKind: StationKind?
            let plannedDistanceMeters: Int?
            let requiredArchSighting: Int?
            let displayTitle: String

            switch descriptor.type {
            case .run:
                runCounter += 1
                runIndex = runCounter
                stationNumber = nil
                isEnteringStation = false
                relatedStationKind = nil
                plannedDistanceMeters = venue.runDistanceMeters(forRunIndex: runCounter)
                requiredArchSighting = venue.inArchSighting(forRunIndex: runCounter)
                displayTitle = "RUN \(runCounter)"

            case .roxZone:
                runIndex = nil
                stationNumber = nil
                plannedDistanceMeters = venue.roxZoneTransitMeters
                requiredArchSighting = nil
                let next = index + 1 < descriptors.count ? descriptors[index + 1] : nil
                let prev = index > 0 ? descriptors[index - 1] : nil
                if let next, next.type == .station {
                    isEnteringStation = true
                    relatedStationKind = next.stationKind
                    displayTitle = "ROXZONE IN"
                } else if let prev, prev.type == .station {
                    isEnteringStation = false
                    relatedStationKind = prev.stationKind
                    displayTitle = "ROXZONE OUT"
                } else {
                    isEnteringStation = false
                    relatedStationKind = nil
                    displayTitle = "ROXZONE"
                }

            case .station:
                stationOrdinal += 1
                runIndex = nil
                isEnteringStation = false
                relatedStationKind = descriptor.stationKind
                plannedDistanceMeters = descriptor.plannedDistanceMeters
                requiredArchSighting = nil
                if let kind = descriptor.stationKind,
                   let officialIndex = StationKind.standardOrder.firstIndex(of: kind) {
                    stationNumber = officialIndex + 1
                } else {
                    stationNumber = stationOrdinal <= 8 ? stationOrdinal : nil
                }

                let name = (descriptor.stationKind?.displayName ?? "STATION").uppercased()
                if let number = stationNumber {
                    let prefix = number < 10 ? "0\(number)" : "\(number)"
                    displayTitle = "\(prefix) \(name)"
                } else {
                    displayTitle = name
                }
            }

            spans.append(VenueSegmentSpan(
                segmentIndex: index,
                type: descriptor.type,
                stationKind: descriptor.stationKind,
                stationNumber: stationNumber,
                runIndex: runIndex,
                isEnteringStation: isEnteringStation,
                relatedStationKind: relatedStationKind,
                startTime: startTime,
                endTime: endTime,
                goalDuration: descriptor.goalDuration.map { $0 * scale },
                displayTitle: displayTitle,
                plannedDistanceMeters: plannedDistanceMeters,
                requiredArchSighting: requiredArchSighting
            ))

            currentTime = endTime
        }

        return spans
    }

    // MARK: - Spatial Sampling

    private func positionAt(
        elapsed: TimeInterval,
        trackGeometry: TrackLoopGeometry
    ) -> VenuePoint {
        guard !spans.isEmpty else {
            return venue.startTunnelPoint.clampedToArena()
        }
        let clampedElapsed = min(max(elapsed, 0.0), totalDuration)
        let isFinished = totalDuration > 0 ? (clampedElapsed >= totalDuration) : true
        let activeSpan = isFinished
            ? spans[spans.count - 1]
            : (spans.first { clampedElapsed < $0.endTime } ?? spans[spans.count - 1])
        let segmentProgress: Double
        if isFinished {
            segmentProgress = 1.0
        } else {
            segmentProgress = activeSpan.duration > 0
                ? min(max((clampedElapsed - activeSpan.startTime) / activeSpan.duration, 0.0), 1.0)
                : 1.0
        }
        return positionAt(
            elapsed: clampedElapsed,
            isFinished: isFinished,
            activeSpan: activeSpan,
            segmentProgress: segmentProgress,
            trackGeometry: trackGeometry
        )
    }

    private func positionAt(
        elapsed: TimeInterval,
        isFinished: Bool,
        activeSpan: VenueSegmentSpan,
        segmentProgress: Double,
        trackGeometry: TrackLoopGeometry
    ) -> VenuePoint {
        if isFinished {
            return venue.finishArchPoint.clampedToArena()
        }

        let u = min(max(segmentProgress, 0.0), 1.0)

        switch activeSpan.type {
        case .run:
            return runPosition(
                runIndex: activeSpan.runIndex ?? 1,
                progress: u,
                trackGeometry: trackGeometry
            ).clampedToArena()

        case .roxZone:
            return roxZonePosition(span: activeSpan, progress: u).clampedToArena()

        case .station:
            return stationPosition(span: activeSpan, progress: u).clampedToArena()
        }
    }

    private func runPosition(
        runIndex: Int,
        progress u: Double,
        trackGeometry: TrackLoopGeometry
    ) -> VenuePoint {
        let fullLoops = max(0, venue.inArchSighting(forRunIndex: runIndex) - 1)
        let startPoint = (runIndex == 1) ? venue.startTunnelPoint : venue.outArchPoint
        let entryGatePoint = venue.usesWallBallArch(forRunIndex: runIndex)
            ? venue.wallBallInArchPoint
            : venue.inArchPoint

        let uStart = trackGeometry.closestFraction(to: startPoint)
        let uEnd = trackGeometry.closestFraction(to: entryGatePoint)

        var forwardArc = (uEnd - uStart).truncatingRemainder(dividingBy: 1.0)
        if forwardArc < 0.0 {
            forwardArc += 1.0
        }
        if forwardArc < 0.05 {
            forwardArc += 1.0
        }
        let totalParameterSpan = Double(fullLoops) + forwardArc

        let entryBlendEnd = 0.05
        let exitBlendStart = 0.95

        if u < entryBlendEnd {
            let s = Self.smoothstep(u / entryBlendEnd)
            let trackEntry = trackGeometry.point(atFraction: uStart)
            return startPoint.interpolated(to: trackEntry, t: s)
        } else if u > exitBlendStart {
            let s = Self.smoothstep((u - exitBlendStart) / (1.0 - exitBlendStart))
            let trackExit = trackGeometry.point(
                atFraction: (uStart + totalParameterSpan).truncatingRemainder(dividingBy: 1.0)
            )
            return trackExit.interpolated(to: entryGatePoint, t: s)
        } else {
            let runTrackT = (u - entryBlendEnd) / (exitBlendStart - entryBlendEnd)
            let param = (uStart + runTrackT * totalParameterSpan).truncatingRemainder(dividingBy: 1.0)
            return trackGeometry.point(atFraction: param)
        }
    }

    private func roxZonePosition(span: VenueSegmentSpan, progress u: Double) -> VenuePoint {
        let bay = span.relatedStationKind.flatMap { venue.bay(for: $0) }
        if span.isEnteringStation, let bay, bay.pathIn.count >= 2 {
            return Self.samplePolyline(bay.pathIn, progress: u)
        }
        if !span.isEnteringStation, let bay, bay.pathOut.count >= 2 {
            return Self.samplePolyline(bay.pathOut, progress: u)
        }

        let rox = venue.roxZoneRect
        if span.isEnteringStation && span.relatedStationKind == .wallBalls {
            let startPoint = venue.wallBallInArchPoint
            let endPoint = bay?.entryPoint ?? rox.center
            return Self.samplePolyline([startPoint, endPoint], progress: u)
        }

        let startPoint: VenuePoint
        let endPoint: VenuePoint
        if span.isEnteringStation {
            startPoint = venue.inArchPoint
            endPoint = bay?.entryPoint ?? rox.center
        } else {
            startPoint = bay?.exitPoint ?? rox.center
            endPoint = venue.outArchPoint
        }

        let spineEntry = projectOntoCorridorSpine(point: startPoint, rect: rox)
        let spineExit = projectOntoCorridorSpine(point: endPoint, rect: rox)

        return Self.samplePolyline([startPoint, spineEntry, spineExit, endPoint], progress: u)
    }

    private func stationPosition(span: VenueSegmentSpan, progress u: Double) -> VenuePoint {
        guard let bay = span.stationKind.flatMap({ venue.bay(for: $0) }) else {
            let center = venue.roxZoneRect.center
            let offset = sin(u * .pi * 6.0) * 0.015
            return VenuePoint(x: center.x + offset, y: center.y)
        }

        let isFinalStation = (span.stationNumber == 8)
            || (span.stationKind == .wallBalls)
            || (span.segmentIndex == spans.count - 1)
        let isSprintToFinish = isFinalStation && (span.segmentIndex == spans.count - 1)

        let entryPhaseEnd = 0.08
        let exitPhaseStart = isSprintToFinish ? 0.85 : 0.92

        if u < entryPhaseEnd {
            let workStart = stationWorkPosition(bay: bay, workProgress: 0.0)
            let s = Self.smoothstep(u / entryPhaseEnd)
            return bay.entryPoint.interpolated(to: workStart, t: s)
        } else if u > exitPhaseStart {
            let workEnd = stationWorkPosition(bay: bay, workProgress: 1.0)
            let s = Self.smoothstep((u - exitPhaseStart) / (1.0 - exitPhaseStart))
            if isSprintToFinish {
                if bay.pathOut.count >= 2 {
                    var finishPath = [workEnd]
                    if let firstOut = bay.pathOut.first, workEnd.distance(to: firstOut) > 1e-4 {
                        finishPath.append(contentsOf: bay.pathOut)
                    } else {
                        finishPath.append(contentsOf: bay.pathOut.dropFirst())
                    }
                    if let lastOut = finishPath.last, lastOut.distance(to: venue.finishArchPoint) > 1e-4 {
                        finishPath.append(venue.finishArchPoint)
                    }
                    return Self.samplePolyline(finishPath, progress: s)
                } else {
                    return Self.samplePolyline([workEnd, bay.exitPoint, venue.finishArchPoint], progress: s)
                }
            } else {
                return workEnd.interpolated(to: bay.exitPoint, t: s)
            }
        } else {
            let workU = (u - entryPhaseEnd) / (exitPhaseStart - entryPhaseEnd)
            return stationWorkPosition(bay: bay, workProgress: workU)
        }
    }

    private func stationWorkPosition(bay: StationBayLayout, workProgress rawU: Double) -> VenuePoint {
        let u = min(max(rawU, 0.0), 1.0)
        let rect = bay.rect

        switch bay.motionStyle {
        case .shuttleLane:
            // 4 back-and-forth shuttles (8 legs) along the bay's major axis
            let legs = 8.0
            let phase = u * legs
            let legIndex = min(Int(floor(phase)), Int(legs) - 1)
            let legT = Self.smoothstep(phase - Double(legIndex))
            let isForward = legIndex.isMultiple(of: 2)
            let axisT = isForward ? legT : (1.0 - legT)
            let laneOffset = isForward ? -0.10 : 0.10

            if rect.width >= rect.height {
                let insetX = rect.width * 0.14
                let minX = rect.minX + insetX
                let maxX = rect.maxX - insetX
                let x = minX + (maxX - minX) * axisT
                let y = rect.center.y + rect.height * laneOffset
                return VenuePoint(x: x, y: y)
            } else {
                let insetY = rect.height * 0.14
                let minY = rect.minY + insetY
                let maxY = rect.maxY - insetY
                let y = minY + (maxY - minY) * axisT
                let x = rect.center.x + rect.width * laneOffset
                return VenuePoint(x: x, y: y)
            }

        case .carryLoop:
            // 2 perimeter loops around the inset bay rectangle
            let insetX = rect.width * 0.18
            let insetY = rect.height * 0.18
            let loopCorners: [VenuePoint] = [
                VenuePoint(x: rect.minX + insetX, y: rect.minY + insetY),
                VenuePoint(x: rect.maxX - insetX, y: rect.minY + insetY),
                VenuePoint(x: rect.maxX - insetX, y: rect.maxY - insetY),
                VenuePoint(x: rect.minX + insetX, y: rect.maxY - insetY),
                VenuePoint(x: rect.minX + insetX, y: rect.minY + insetY)
            ]
            let loopPhase = (u * 2.0).truncatingRemainder(dividingBy: 1.0)
            let effectiveU = (u >= 1.0) ? 1.0 : loopPhase
            return Self.samplePolyline(loopCorners, progress: effectiveU)

        case .ergRow:
            let pulse = sin(u * .pi * 10.0)
            let sway = cos(u * .pi * 5.0)
            return VenuePoint(
                x: rect.center.x + rect.width * 0.08 * sway,
                y: rect.center.y + rect.height * 0.10 * pulse
            )

        case .targetRig:
            let pulse = sin(u * .pi * 8.0)
            let drift = sin(u * .pi * 4.0)
            return VenuePoint(
                x: rect.center.x + rect.width * 0.09 * drift,
                y: rect.center.y + rect.height * 0.08 * pulse
            )
        }
    }

    private func projectOntoCorridorSpine(point: VenuePoint, rect: VenueRect) -> VenuePoint {
        if rect.width >= rect.height {
            let pad = min(0.02, rect.width * 0.1)
            let clampedX = min(max(point.x, rect.minX + pad), rect.maxX - pad)
            return VenuePoint(x: clampedX, y: rect.center.y)
        } else {
            let pad = min(0.02, rect.height * 0.1)
            let clampedY = min(max(point.y, rect.minY + pad), rect.maxY - pad)
            return VenuePoint(x: rect.center.x, y: clampedY)
        }
    }

    private func computeHeading(
        at elapsed: TimeInterval,
        isFinished: Bool,
        currentPosition: VenuePoint,
        trackGeometry: TrackLoopGeometry
    ) -> Double {
        guard totalDuration > 0 else { return 0.0 }
        let dt = min(max(totalDuration * 0.0005, 0.05), 0.5)
        let prevTime = max(elapsed - dt, 0.0)
        let nextTime = isFinished ? elapsed : min(elapsed + dt, totalDuration)

        let pPrev = positionAt(elapsed: prevTime, trackGeometry: trackGeometry)
        let pNext = isFinished
            ? currentPosition
            : positionAt(elapsed: nextTime, trackGeometry: trackGeometry)

        let dx = pNext.x - pPrev.x
        let dy = pNext.y - pPrev.y
        if hypot(dx, dy) < 1e-6 {
            return 0.0
        }
        let angle = atan2(dy, dx)
        return angle.isFinite ? angle : 0.0
    }

    private func computeTrail(
        upTo elapsed: TimeInterval,
        currentPosition: VenuePoint,
        trackGeometry: TrackLoopGeometry
    ) -> [VenuePoint] {
        guard elapsed > 0 else {
            return [currentPosition]
        }

        let sampleCount = 14
        let idealWindow = min(max(totalDuration * 0.018, 12.0), 60.0)
        let window = min(elapsed, idealWindow)
        guard window > 0 else {
            return [currentPosition]
        }

        var points: [VenuePoint] = []
        points.reserveCapacity(sampleCount)

        for i in 0..<sampleCount {
            let fraction = Double(i) / Double(sampleCount - 1)
            let sampleTime = elapsed - window * (1.0 - fraction)
            points.append(positionAt(elapsed: sampleTime, trackGeometry: trackGeometry))
        }

        return points
    }

    private func resolveHighlightedArch(
        isFinished: Bool,
        activeSpan: VenueSegmentSpan,
        segmentProgress: Double
    ) -> VenueArchKind? {
        if isFinished {
            return .finishArch
        }
        switch activeSpan.type {
        case .run:
            let runIdx = activeSpan.runIndex ?? 1
            if runIdx == 1 && segmentProgress < 0.12 {
                return .startTunnel
            } else if segmentProgress > 0.88 {
                return venue.usesWallBallArch(forRunIndex: runIdx) ? .wallBallInArch : .inArch
            } else if runIdx >= 2 && segmentProgress < 0.08 {
                return .outArch
            }
            return nil

        case .roxZone:
            if activeSpan.isEnteringStation {
                return (activeSpan.relatedStationKind == .wallBalls) ? .wallBallInArch : .inArch
            } else {
                return .outArch
            }

        case .station:
            let isFinalStation = (activeSpan.stationNumber == 8)
                || (activeSpan.stationKind == .wallBalls)
                || (activeSpan.segmentIndex == spans.count - 1)
            if isFinalStation && segmentProgress >= 0.85 {
                return .finishArch
            }
            return nil
        }
    }

    // MARK: - Math Helpers

    private static func smoothstep(_ x: Double) -> Double {
        let t = min(max(x, 0.0), 1.0)
        return t * t * (3.0 - 2.0 * t)
    }

    private static func samplePolyline(_ points: [VenuePoint], progress u: Double) -> VenuePoint {
        guard let first = points.first else { return VenuePoint(x: 0.5, y: 0.5) }
        guard points.count > 1 else { return first }

        let clampedU = min(max(u, 0.0), 1.0)
        var cumulative: [Double] = [0.0]
        cumulative.reserveCapacity(points.count)

        var total: Double = 0.0
        for i in 0..<(points.count - 1) {
            total += points[i].distance(to: points[i + 1])
            cumulative.append(total)
        }

        guard total > 1e-9 else { return first }

        let target = clampedU * total
        for i in 0..<(points.count - 1) {
            let startDist = cumulative[i]
            let endDist = cumulative[i + 1]
            if target <= endDist || i == points.count - 2 {
                let segLen = max(endDist - startDist, 1e-9)
                let localT = (target - startDist) / segLen
                return points[i].interpolated(to: points[i + 1], t: localT)
            }
        }
        return points[points.count - 1]
    }
}

// MARK: - Closed Track Loop Geometry

private struct TrackLoopGeometry {
    private let waypoints: [VenuePoint]
    private let cumulativeLengths: [Double]
    private let totalLength: Double

    init(waypoints: [VenuePoint]) {
        self.waypoints = waypoints
        guard waypoints.count >= 2 else {
            self.cumulativeLengths = [0.0]
            self.totalLength = 0.0
            return
        }

        var lengths: [Double] = [0.0]
        lengths.reserveCapacity(waypoints.count + 1)
        var running: Double = 0.0
        for i in 0..<waypoints.count {
            let next = waypoints[(i + 1) % waypoints.count]
            running += waypoints[i].distance(to: next)
            lengths.append(running)
        }
        self.cumulativeLengths = lengths
        self.totalLength = running
    }

    func point(atFraction rawFraction: Double) -> VenuePoint {
        guard let first = waypoints.first else { return VenuePoint(x: 0.5, y: 0.5) }
        guard waypoints.count >= 2, totalLength > 1e-9 else { return first }

        var f = rawFraction.truncatingRemainder(dividingBy: 1.0)
        if f < 0 { f += 1.0 }

        let targetDist = f * totalLength
        for i in 0..<waypoints.count {
            let startDist = cumulativeLengths[i]
            let endDist = cumulativeLengths[i + 1]
            if targetDist <= endDist || i == waypoints.count - 1 {
                let segLen = max(endDist - startDist, 1e-9)
                let localT = (targetDist - startDist) / segLen
                let next = waypoints[(i + 1) % waypoints.count]
                return waypoints[i].interpolated(to: next, t: localT)
            }
        }
        return first
    }

    func closestFraction(to target: VenuePoint) -> Double {
        guard waypoints.count >= 2, totalLength > 1e-9 else { return 0.0 }

        var bestDistSq = Double.infinity
        var bestArcDist = 0.0

        for i in 0..<waypoints.count {
            let a = waypoints[i]
            let b = waypoints[(i + 1) % waypoints.count]
            let abx = b.x - a.x
            let aby = b.y - a.y
            let lenSq = abx * abx + aby * aby
            let t: Double
            if lenSq > 1e-12 {
                let rawT = ((target.x - a.x) * abx + (target.y - a.y) * aby) / lenSq
                t = min(max(rawT, 0.0), 1.0)
            } else {
                t = 0.0
            }
            let projX = a.x + abx * t
            let projY = a.y + aby * t
            let dx = target.x - projX
            let dy = target.y - projY
            let distSq = dx * dx + dy * dy
            if distSq < bestDistSq {
                bestDistSq = distSq
                let segLen = cumulativeLengths[i + 1] - cumulativeLengths[i]
                bestArcDist = cumulativeLengths[i] + segLen * t
            }
        }

        return bestArcDist / totalLength
    }
}
