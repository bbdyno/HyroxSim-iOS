//
//  VenueArenaCanvasView.swift
//  HyroxSim
//
//  Created by bbdyno on 12/7/26.
//

import SwiftUI
import UIKit
import HyroxCore

/// Interactive 2D CAD & 3D Isometric telemetry arena map rendering the selected HYROX venue
/// with official HYROX floorplan layers: hall footprint, ancillary zones & ceremony stage,
/// RUN COURSE ribbon with directional chevrons & bridge hatching, RoxZone walkways & vectors,
/// exact proportional station polygons, iconic yellow gate blocks, hydration/medic markers,
/// glowing comet trail, and athlete beacon.
struct VenueArenaCanvasView: View {

    let viewModel: VenueSimulationViewModel

    private static let canvasBackground = Color(red: 10.0 / 255.0, green: 12.0 / 255.0, blue: 17.0 / 255.0)
    private static let hallFillColor = Color(red: 15.0 / 255.0, green: 18.0 / 255.0, blue: 25.0 / 255.0)
    private static let trackBedColor = Color(red: 0.16, green: 0.18, blue: 0.23)
    private static let stationUpcomingFill = Color(red: 0.10, green: 0.12, blue: 0.16)
    private static let stationHighlightYellow = Color(red: 1.0, green: 224.0 / 255.0, blue: 27.0 / 255.0)
    private static let gateYellow = Color(red: 1.0, green: 230.0 / 255.0, blue: 0.0)
    private static let wallBallGateLimeGold = Color(red: 0.72, green: 0.96, blue: 0.25)

    var body: some View {
        let venue = viewModel.selectedVenue
        let snapshot = viewModel.snapshot
        let selectedStationNumber = viewModel.selectedStationNumber
        let is3DMode = viewModel.is3DMode

        GeometryReader { proxy in
            Canvas { context, size in
                let canvasRect = CGRect(origin: .zero, size: size)
                guard canvasRect.width > 40, canvasRect.height > 40 else { return }

                let projector = ArenaProjector(
                    canvasRect: canvasRect,
                    venue: venue,
                    is3DMode: is3DMode
                )

                drawEngineeringGrid(in: canvasRect, projector: projector, context: &context)
                drawBuildingFootprint(venue: venue, projector: projector, context: &context)
                drawNonGateAncillaryZones(venue: venue, projector: projector, context: &context)
                drawOuterTrackAndBridges(venue: venue, snapshot: snapshot, projector: projector, context: &context)
                drawRoxZoneAndPaths(
                    venue: venue,
                    snapshot: snapshot,
                    selectedStationNumber: selectedStationNumber,
                    projector: projector,
                    context: &context
                )
                drawStationBays(
                    venue: venue,
                    snapshot: snapshot,
                    selectedStationNumber: selectedStationNumber,
                    projector: projector,
                    context: &context
                )
                drawGatesHydrationAndMedic(
                    venue: venue,
                    snapshot: snapshot,
                    projector: projector,
                    canvasRect: canvasRect,
                    context: &context
                )
                drawCometTrail(snapshot: snapshot, projector: projector, context: &context)
                drawAthletePuck(snapshot: snapshot, projector: projector, context: &context)
                drawScaleBarAndStamp(
                    venue: venue,
                    projector: projector,
                    canvasRect: canvasRect,
                    context: &context
                )
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .gesture(
                SpatialTapGesture()
                    .onEnded { value in
                        handleTap(
                            at: value.location,
                            size: proxy.size,
                            venue: venue,
                            is3DMode: is3DMode
                        )
                    }
            )
        }
        .frame(height: 280)
        .background(Self.canvasBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.09), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .task(id: viewModel.isPlaying) {
            guard viewModel.isPlaying else { return }
            let clock = ContinuousClock()
            var lastTick = clock.now
            while !Task.isCancelled && viewModel.isPlaying {
                do {
                    try await clock.sleep(for: .milliseconds(33))
                } catch {
                    break
                }
                let now = clock.now
                let elapsed = lastTick.duration(to: now)
                lastTick = now
                let dt = Double(elapsed.components.seconds)
                    + Double(elapsed.components.attoseconds) / 1_000_000_000_000_000_000
                viewModel.advanceTick(dt: min(max(dt, 0.001), 0.1))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(venue.defaultName), \(venue.venueHallName)")
        .accessibilityValue(viewModel.segmentReadoutText)
    }

    // MARK: - True Aspect Ratio & 3D Isometric Projector

    private struct ArenaProjector {
        let canvasRect: CGRect
        let blueprintRect: CGRect
        let is3DMode: Bool
        let isoScale: CGFloat

        var fittedHeight: CGFloat { blueprintRect.height }

        init(canvasRect: CGRect, venue: HyroxVenue, is3DMode: Bool) {
            self.canvasRect = canvasRect
            self.is3DMode = is3DMode

            let fitBounds = canvasRect.insetBy(dx: 16, dy: 22)
            let clampedAspect = min(max(CGFloat(venue.aspectRatio), 1.15), 3.6)
            let containerAspect = fitBounds.width / max(fitBounds.height, 1)

            let fittedWidth: CGFloat
            let fittedHeight: CGFloat
            if containerAspect >= clampedAspect {
                fittedHeight = fitBounds.height
                fittedWidth = fittedHeight * clampedAspect
            } else {
                fittedWidth = fitBounds.width
                fittedHeight = fittedWidth / clampedAspect
            }

            let bpRect = CGRect(
                x: fitBounds.midX - fittedWidth * 0.5,
                y: fitBounds.midY - fittedHeight * 0.5,
                width: fittedWidth,
                height: fittedHeight
            )
            self.blueprintRect = bpRect

            if is3DMode {
                let halfW = bpRect.width * 0.5
                let halfH = bpRect.height * 0.5
                let maxIsoDx = halfW * 0.86 + halfH * 0.38
                let maxIsoDy = halfW * 0.17 + halfH * 0.60
                let availHalfW = max(canvasRect.width * 0.5 - 14, 40)
                let availHalfH = max(canvasRect.height * 0.5 - 24, 40)
                let scaleX = maxIsoDx > 1 ? availHalfW / maxIsoDx : 1.0
                let scaleY = maxIsoDy > 1 ? availHalfH / maxIsoDy : 1.0
                self.isoScale = min(1.0, scaleX, scaleY)
            } else {
                self.isoScale = 1.0
            }
        }

        func project(_ point: VenuePoint, zMeters: CGFloat = 0) -> CGPoint {
            let px = blueprintRect.minX + point.x * blueprintRect.width
            let py = blueprintRect.minY + point.y * blueprintRect.height
            guard is3DMode else {
                return CGPoint(x: px, y: py)
            }
            let cx = canvasRect.midX
            let cy = canvasRect.midY
            let dx = (px - cx) * isoScale
            let dy = (py - cy) * isoScale
            let isoX = cx + dx * 0.86 - dy * 0.38
            let isoY = cy + 6 + dx * 0.17 + dy * 0.60 - zMeters * 1.65
            return CGPoint(x: isoX, y: isoY)
        }

        func quadCorners(for rect: VenueRect, zMeters: CGFloat = 0) -> [CGPoint] {
            [
                project(VenuePoint(x: rect.minX, y: rect.minY), zMeters: zMeters),
                project(VenuePoint(x: rect.maxX, y: rect.minY), zMeters: zMeters),
                project(VenuePoint(x: rect.maxX, y: rect.maxY), zMeters: zMeters),
                project(VenuePoint(x: rect.minX, y: rect.maxY), zMeters: zMeters)
            ]
        }

        func quadPath(for rect: VenueRect, zMeters: CGFloat = 0) -> Path {
            polygonPath(from: quadCorners(for: rect, zMeters: zMeters))
        }

        func polygonPath(for points: [VenuePoint], zMeters: CGFloat = 0) -> Path {
            polygonPath(from: points.map { project($0, zMeters: zMeters) })
        }

        func openPath(for points: [VenuePoint], zMeters: CGFloat = 0) -> Path {
            var path = Path()
            let screenPoints = points.map { project($0, zMeters: zMeters) }
            guard let first = screenPoints.first else { return path }
            path.move(to: first)
            for pt in screenPoints.dropFirst() {
                path.addLine(to: pt)
            }
            return path
        }

        func polygonPath(from screenPoints: [CGPoint]) -> Path {
            var path = Path()
            guard let first = screenPoints.first else { return path }
            path.move(to: first)
            for pt in screenPoints.dropFirst() {
                path.addLine(to: pt)
            }
            path.closeSubpath()
            return path
        }

        func scaleBarWidth(forHallWidthMeters hallWidthMeters: Int) -> CGFloat {
            let meters = CGFloat(max(hallWidthMeters, 1))
            let basePixels = (50.0 / meters) * blueprintRect.width
            let projectedPixels = is3DMode ? basePixels * isoScale * 0.86 : basePixels
            return min(max(projectedPixels, 18), 96)
        }

        func projectedBounds(for points: [VenuePoint], zMeters: CGFloat) -> CGRect {
            let screenPoints = points.map { project($0, zMeters: zMeters) }
            let xs = screenPoints.map(\.x)
            let ys = screenPoints.map(\.y)
            guard let minX = xs.min(), let maxX = xs.max(),
                  let minY = ys.min(), let maxY = ys.max() else {
                return .zero
            }
            return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        }

        func projectedBayBounds(for rect: VenueRect, zMeters: CGFloat) -> CGRect {
            let corners = quadCorners(for: rect, zMeters: zMeters)
            let xs = corners.map(\.x)
            let ys = corners.map(\.y)
            guard let minX = xs.min(), let maxX = xs.max(),
                  let minY = ys.min(), let maxY = ys.max() else {
                return .zero
            }
            return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        }
    }

    // MARK: - Tap Handling (2D & 3D)

    private func handleTap(at location: CGPoint, size: CGSize, venue: HyroxVenue, is3DMode: Bool) {
        let canvasRect = CGRect(origin: .zero, size: size)
        guard canvasRect.width > 40, canvasRect.height > 40 else { return }

        let projector = ArenaProjector(
            canvasRect: canvasRect,
            venue: venue,
            is3DMode: is3DMode
        )

        let topZ: CGFloat = is3DMode ? 2.5 : 0
        if let directBay = venue.stationBays.first(where: { bay in
            let pts = Self.bayPolygonPoints(for: bay)
            let topPoly = pts.map { projector.project($0, zMeters: topZ) }
            if Self.polygonContains(location, polygon: topPoly) {
                return true
            }
            if is3DMode {
                let basePoly = pts.map { projector.project($0, zMeters: 0) }
                return Self.polygonContains(location, polygon: basePoly)
            }
            return false
        }) {
            triggerStationJump(directBay.stationNumber)
            return
        }

        var nearestBay: (number: Int, distance: CGFloat)?
        for bay in venue.stationBays {
            let centroid = Self.polygonCentroid(Self.bayPolygonPoints(for: bay))
            let centerPt = projector.project(centroid, zMeters: topZ)
            let dist = hypot(location.x - centerPt.x, location.y - centerPt.y)
            if dist <= 28, nearestBay == nil || dist < nearestBay!.distance {
                nearestBay = (bay.stationNumber, dist)
            }
        }

        if let hit = nearestBay {
            triggerStationJump(hit.number)
        }
    }

    private func triggerStationJump(_ stationNumber: Int) {
        let haptic = UIImpactFeedbackGenerator(style: .light)
        haptic.impactOccurred()
        viewModel.jumpToStation(stationNumber)
    }

    private static func polygonContains(_ point: CGPoint, polygon: [CGPoint]) -> Bool {
        guard polygon.count >= 3 else { return false }
        var inside = false
        var j = polygon.count - 1
        for i in 0..<polygon.count {
            let pi = polygon[i]
            let pj = polygon[j]
            let intersects = ((pi.y > point.y) != (pj.y > point.y))
                && (point.x < (pj.x - pi.x) * (point.y - pi.y) / ((pj.y - pi.y) == 0 ? 0.0001 : (pj.y - pi.y)) + pi.x)
            if intersects {
                inside.toggle()
            }
            j = i
        }
        return inside
    }

    // MARK: - Drawing Layers

    private func drawEngineeringGrid(
        in canvasRect: CGRect,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        var gridPath = Path()
        let step: CGFloat = 24
        var x = step
        while x < canvasRect.width {
            gridPath.move(to: CGPoint(x: x, y: canvasRect.minY))
            gridPath.addLine(to: CGPoint(x: x, y: canvasRect.maxY))
            x += step
        }
        var y = step
        while y < canvasRect.height {
            gridPath.move(to: CGPoint(x: canvasRect.minX, y: y))
            gridPath.addLine(to: CGPoint(x: canvasRect.maxX, y: y))
            y += step
        }
        context.stroke(gridPath, with: .color(.white.opacity(0.022)), lineWidth: 0.6)

        var bpGrid = Path()
        let divisions = 8
        for i in 1..<divisions {
            let t = Double(i) / Double(divisions)
            bpGrid.move(to: projector.project(VenuePoint(x: t, y: 0), zMeters: 0))
            bpGrid.addLine(to: projector.project(VenuePoint(x: t, y: 1), zMeters: 0))
            bpGrid.move(to: projector.project(VenuePoint(x: 0, y: t), zMeters: 0))
            bpGrid.addLine(to: projector.project(VenuePoint(x: 1, y: t), zMeters: 0))
        }
        context.stroke(bpGrid, with: .color(.white.opacity(0.026)), lineWidth: 0.6)
    }

    // Layer 1 — Architectural Hall Footprint
    private func drawBuildingFootprint(
        venue: HyroxVenue,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        let polygon = venue.hallFootprintPolygon
        guard polygon.count >= 3 else { return }

        let floorPath = projector.polygonPath(for: polygon, zMeters: 0)
        context.fill(floorPath, with: .color(Self.hallFillColor))
        context.stroke(
            floorPath,
            with: .color(Color.white.opacity(0.24)),
            style: StrokeStyle(lineWidth: 1.5, lineJoin: .round)
        )

        if projector.is3DMode {
            let wallHeight: CGFloat = 7.0
            let basePts = polygon.map { projector.project($0, zMeters: 0) }
            let topPts = polygon.map { projector.project($0, zMeters: wallHeight) }

            for idx in 0..<polygon.count {
                let next = (idx + 1) % polygon.count
                let face = projector.polygonPath(from: [
                    basePts[idx],
                    basePts[next],
                    topPts[next],
                    topPts[idx]
                ])
                context.fill(face, with: .color(.white.opacity(0.032)))

                var pillar = Path()
                pillar.move(to: basePts[idx])
                pillar.addLine(to: topPts[idx])
                context.stroke(pillar, with: .color(.white.opacity(0.09)), lineWidth: 0.7)
            }

            let topRim = projector.polygonPath(from: topPts)
            context.stroke(
                topRim,
                with: .color(Color(DesignTokens.Color.accent).opacity(0.26)),
                style: StrokeStyle(lineWidth: 1.1, lineJoin: .round)
            )
        }

        // Legacy architectural hall partitions when no official ancillary zones exist
        if venue.ancillaryZones.isEmpty {
            for zone in venue.hallZones {
                let zonePath = projector.quadPath(for: zone.rect, zMeters: 0)
                context.stroke(
                    zonePath,
                    with: .color(.white.opacity(0.10)),
                    style: StrokeStyle(lineWidth: 0.8, dash: [4, 4])
                )

                let labelPos = projector.project(
                    VenuePoint(
                        x: zone.rect.center.x,
                        y: zone.rect.minY + min(0.045, zone.rect.height * 0.25)
                    ),
                    zMeters: 0
                )
                let label = Text(zone.label.uppercased())
                    .font(.system(size: 6.5, weight: .heavy, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.24))
                context.draw(context.resolve(label), at: labelPos, anchor: .center)
            }
        }
    }

    // Layer 2 — Non-Gate Ancillary Architectural Zones
    private func drawNonGateAncillaryZones(
        venue: HyroxVenue,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        for zone in venue.ancillaryZones {
            guard zone.polygon.count >= 3 else { continue }

            switch zone.kind {
            case .warmupZone, .finishZone, .sponsorZone, .viewingArea:
                let zonePath = projector.polygonPath(for: zone.polygon, zMeters: 0)
                let fillOpacity = zone.kind == .finishZone ? 0.07 : 0.035
                context.fill(zonePath, with: .color(Color.white.opacity(fillOpacity)))
                context.stroke(
                    zonePath,
                    with: .color(Color.white.opacity(0.18)),
                    style: StrokeStyle(lineWidth: 0.8, lineJoin: .round)
                )

                let bounds = projector.projectedBounds(for: zone.polygon, zMeters: 0)
                let displayLabel = zone.label.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                if bounds.width > 28, bounds.height > 10, !displayLabel.isEmpty {
                    let center = projector.project(Self.polygonCentroid(zone.polygon), zMeters: 0)
                    let fontSize: CGFloat = bounds.width < 56 ? 5.2 : 6.0
                    let text = Text(displayLabel)
                        .font(.system(size: fontSize, weight: .heavy, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.46))
                    let resolved = context.resolve(text)
                    let textWidth = resolved.measure(in: CGSize(width: 200, height: 20)).width
                    let clampedX = min(
                        max(center.x, bounds.minX + textWidth * 0.5 + 2),
                        max(bounds.minX + textWidth * 0.5 + 2, bounds.maxX - textWidth * 0.5 - 2)
                    )
                    context.draw(resolved, at: CGPoint(x: clampedX, y: center.y), anchor: .center)
                }

            case .ceremonyStage:
                let zStage: CGFloat = projector.is3DMode ? 1.2 : 0
                if projector.is3DMode {
                    let basePts = zone.polygon.map { projector.project($0, zMeters: 0) }
                    let topPts = zone.polygon.map { projector.project($0, zMeters: zStage) }
                    for idx in 0..<zone.polygon.count {
                        let next = (idx + 1) % zone.polygon.count
                        let side = projector.polygonPath(from: [basePts[idx], basePts[next], topPts[next], topPts[idx]])
                        context.fill(side, with: .color(Self.gateYellow.opacity(0.45)))
                    }
                }
                let stagePath = projector.polygonPath(for: zone.polygon, zMeters: zStage)
                context.fill(stagePath, with: .color(Self.gateYellow.opacity(0.88)))
                context.stroke(
                    stagePath,
                    with: .color(.black.opacity(0.55)),
                    style: StrokeStyle(lineWidth: 0.8, lineJoin: .round)
                )

                let bounds = projector.projectedBounds(for: zone.polygon, zMeters: zStage)
                if bounds.width > 16, bounds.height > 9 {
                    let center = projector.project(Self.polygonCentroid(zone.polygon), zMeters: zStage)
                    let stageLabel = Text("STAGE")
                        .font(.system(size: 6.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(Color.black)
                    context.draw(context.resolve(stageLabel), at: center, anchor: .center)
                }

            case .bridgeCrossing, .startTunnel, .inArch, .outArch, .wallBallArch, .finishArch:
                // Drawn in Layer 3 (.bridgeCrossing) and Layer 6 (gate blocks)
                continue
            }
        }
    }

    // Layer 3 — Official RUN COURSE Ribbon + Directional Chevrons + Bridge Hatching
    private func drawOuterTrackAndBridges(
        venue: HyroxVenue,
        snapshot: VenueSimulationSnapshot,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        let waypoints = venue.outerTrackWaypoints
        guard waypoints.count >= 2 else { return }

        let trackPath = projector.polygonPath(for: waypoints, zMeters: 0)
        let isRunActive = !snapshot.isFinished && snapshot.activeSpan.type == .run
        let runColor = Color(DesignTokens.Color.runAccent)

        let rawTrackWidth = max(13.0, min(24.0, projector.fittedHeight * CGFloat(venue.trackWidthRatio)))
        let trackWidth = projector.is3DMode ? max(11.0, rawTrackWidth * projector.isoScale) : rawTrackWidth

        // Outer curb border
        context.stroke(
            trackPath,
            with: .color(Color.white.opacity(0.32)),
            style: StrokeStyle(lineWidth: trackWidth + 2.4, lineCap: .round, lineJoin: .round)
        )

        // Asphalt ribbon bed
        context.stroke(
            trackPath,
            with: .color(Self.trackBedColor),
            style: StrokeStyle(lineWidth: trackWidth, lineCap: .round, lineJoin: .round)
        )

        // Electric cyan-blue active run lane glow
        if isRunActive {
            context.stroke(
                trackPath,
                with: .color(runColor.opacity(0.28)),
                style: StrokeStyle(lineWidth: trackWidth, lineCap: .round, lineJoin: .round)
            )
            context.stroke(
                trackPath,
                with: .color(runColor.opacity(0.75)),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
            )
        }

        // Directional chevrons (~8 evenly spaced along closed loop)
        drawTrackDirectionalChevrons(
            waypoints: waypoints,
            direction: venue.trackDirection,
            isRunActive: isRunActive,
            projector: projector,
            context: &context
        )

        // Bridge Crossing Hatching (45° parallel white lines)
        for zone in venue.ancillaryZones where zone.kind == .bridgeCrossing && zone.polygon.count >= 3 {
            let bridgePath = projector.polygonPath(for: zone.polygon, zMeters: 0)
            let bounds = projector.projectedBounds(for: zone.polygon, zMeters: 0)

            context.drawLayer { layerContext in
                layerContext.clip(to: bridgePath)
                layerContext.fill(bridgePath, with: .color(Color.white.opacity(0.06)))

                var hatch = Path()
                let spacing: CGFloat = 4.5
                let span = bounds.width + bounds.height
                var offset: CGFloat = -bounds.height
                while offset <= span {
                    hatch.move(to: CGPoint(x: bounds.minX + offset, y: bounds.maxY))
                    hatch.addLine(to: CGPoint(x: bounds.minX + offset + bounds.height, y: bounds.minY))
                    offset += spacing
                }
                layerContext.stroke(hatch, with: .color(Color.white.opacity(0.32)), lineWidth: 0.9)
            }

            context.stroke(
                bridgePath,
                with: .color(Color.white.opacity(0.38)),
                style: StrokeStyle(lineWidth: 0.9, lineJoin: .round)
            )
        }
    }

    private func drawTrackDirectionalChevrons(
        waypoints: [VenuePoint],
        direction: VenueTrackDirection,
        isRunActive: Bool,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        var screenPts = waypoints.map { projector.project($0, zMeters: 0) }
        guard screenPts.count >= 3 else { return }

        // Orient polygon loop to match `venue.trackDirection` in screen coordinates (+y down).
        // Signed area > 0 means clockwise on screen; < 0 means counter-clockwise on screen.
        var signedArea: CGFloat = 0
        for i in 0..<screenPts.count {
            let p1 = screenPts[i]
            let p2 = screenPts[(i + 1) % screenPts.count]
            signedArea += (p1.x * p2.y - p2.x * p1.y)
        }
        let isCurrentlyClockwise = signedArea > 0
        let wantsClockwise = (direction == .clockwise)
        if isCurrentlyClockwise != wantsClockwise {
            screenPts.reverse()
        }

        // Compute cumulative perimeter lengths
        var edgeLengths: [CGFloat] = []
        var totalLength: CGFloat = 0
        for i in 0..<screenPts.count {
            let a = screenPts[i]
            let b = screenPts[(i + 1) % screenPts.count]
            let len = hypot(b.x - a.x, b.y - a.y)
            edgeLengths.append(len)
            totalLength += len
        }
        guard totalLength > 20 else { return }

        let arrowColor = Color.white.opacity(isRunActive ? 0.80 : 0.45)
        let sampleCount = 8

        for sampleIdx in 0..<sampleCount {
            let targetDist = totalLength * (CGFloat(sampleIdx) + 0.5) / CGFloat(sampleCount)
            var remaining = targetDist
            var chosenPoint = screenPts[0]
            var tangentAngle: CGFloat = 0

            for i in 0..<screenPts.count {
                let len = edgeLengths[i]
                if remaining <= len || i == screenPts.count - 1 {
                    let a = screenPts[i]
                    let b = screenPts[(i + 1) % screenPts.count]
                    let t = len > 0.001 ? min(max(remaining / len, 0), 1) : 0
                    chosenPoint = CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
                    tangentAngle = atan2(b.y - a.y, b.x - a.x)
                    break
                }
                remaining -= len
            }

            let tipDist: CGFloat = 3.0
            let wingBack: CGFloat = 2.4
            let wingSpread: CGFloat = 2.7
            let cosA = cos(tangentAngle)
            let sinA = sin(tangentAngle)

            let tip = CGPoint(
                x: chosenPoint.x + cosA * tipDist,
                y: chosenPoint.y + sinA * tipDist
            )
            let leftWing = CGPoint(
                x: chosenPoint.x - cosA * wingBack + sinA * wingSpread,
                y: chosenPoint.y - sinA * wingBack - cosA * wingSpread
            )
            let rightWing = CGPoint(
                x: chosenPoint.x - cosA * wingBack - sinA * wingSpread,
                y: chosenPoint.y - sinA * wingBack + cosA * wingSpread
            )

            var chevron = Path()
            chevron.move(to: leftWing)
            chevron.addLine(to: tip)
            chevron.addLine(to: rightWing)

            context.stroke(
                chevron,
                with: .color(arrowColor),
                style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round)
            )
        }
    }

    // Layer 4 — RoxZone Walkways + Active pathIn / pathOut Vector
    private func drawRoxZoneAndPaths(
        venue: HyroxVenue,
        snapshot: VenueSimulationSnapshot,
        selectedStationNumber: Int?,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        let isRoxActive = !snapshot.isFinished && snapshot.activeSpan.type == .roxZone
        let roxColor = Color(DesignTokens.Color.roxZoneAccent)
        let fillOpacity = isRoxActive ? 0.20 : 0.07
        let strokeOpacity = isRoxActive ? 0.88 : 0.34

        let polygons: [[VenuePoint]]
        if !venue.roxZonePolygons.isEmpty {
            polygons = venue.roxZonePolygons
        } else {
            let r = venue.roxZoneRect
            polygons = [[
                VenuePoint(x: r.minX, y: r.minY),
                VenuePoint(x: r.maxX, y: r.minY),
                VenuePoint(x: r.maxX, y: r.maxY),
                VenuePoint(x: r.minX, y: r.maxY)
            ]]
        }

        var largestBounds: CGRect = .zero
        var largestCentroid: VenuePoint?

        for poly in polygons where poly.count >= 3 {
            let roxPath = projector.polygonPath(for: poly, zMeters: 0)
            context.fill(roxPath, with: .color(roxColor.opacity(fillOpacity)))
            context.stroke(
                roxPath,
                with: .color(roxColor.opacity(strokeOpacity)),
                style: StrokeStyle(lineWidth: isRoxActive ? 1.3 : 0.9, dash: [4, 3])
            )

            let bounds = projector.projectedBounds(for: poly, zMeters: 0)
            if bounds.width * bounds.height > largestBounds.width * largestBounds.height {
                largestBounds = bounds
                largestCentroid = Self.polygonCentroid(poly)
            }
        }

        if let centroid = largestCentroid, largestBounds.width > 40, largestBounds.height > 11 {
            let label = Text("ROXZONE")
                .font(.system(size: 6.8, weight: .heavy, design: .monospaced))
                .foregroundStyle(roxColor.opacity(isRoxActive ? 0.92 : 0.38))
            context.draw(
                context.resolve(label),
                at: projector.project(centroid, zMeters: 0),
                anchor: .center
            )
        }

        // Draw active or selected bay's pathIn (cyan dashed) & pathOut (amber dashed)
        let focusedStationNumber: Int?
        if !snapshot.isFinished {
            if let num = snapshot.activeSpan.stationNumber {
                focusedStationNumber = num
            } else if snapshot.activeSpan.type == .roxZone,
                      let relatedKind = snapshot.activeSpan.relatedStationKind {
                focusedStationNumber = venue.stationBays.first(where: { $0.kind == relatedKind })?.stationNumber
            } else {
                focusedStationNumber = selectedStationNumber
            }
        } else {
            focusedStationNumber = selectedStationNumber
        }

        if let targetStation = focusedStationNumber,
           let bay = venue.stationBays.first(where: { $0.stationNumber == targetStation }) {
            let inColor = Color(DesignTokens.Color.inArchAccent)
            let outColor = Color(DesignTokens.Color.outArchAccent)

            if bay.pathIn.count >= 2 {
                let inPath = projector.openPath(for: bay.pathIn, zMeters: 0)
                context.stroke(
                    inPath,
                    with: .color(inColor.opacity(0.88)),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round, dash: [4, 3])
                )
                if let last = bay.pathIn.last {
                    let pt = projector.project(last, zMeters: 0)
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - 2.2, y: pt.y - 2.2, width: 4.4, height: 4.4)),
                        with: .color(inColor)
                    )
                }
            }

            if bay.pathOut.count >= 2 {
                let outPath = projector.openPath(for: bay.pathOut, zMeters: 0)
                context.stroke(
                    outPath,
                    with: .color(outColor.opacity(0.88)),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round, dash: [4, 3])
                )
                if let last = bay.pathOut.last {
                    let pt = projector.project(last, zMeters: 0)
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - 2.2, y: pt.y - 2.2, width: 4.4, height: 4.4)),
                        with: .color(outColor)
                    )
                }
            }
        }
    }

    // Layer 5 — Exact Proportional Station Polygons
    private func drawStationBays(
        venue: HyroxVenue,
        snapshot: VenueSimulationSnapshot,
        selectedStationNumber: Int?,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        let accent = Color(DesignTokens.Color.accent)
        let activeStationNumber = (!snapshot.isFinished && snapshot.activeSpan.type == .station)
            ? snapshot.activeSpan.stationNumber
            : nil

        let orderedBays: [StationBayLayout]
        if projector.is3DMode {
            orderedBays = venue.stationBays.sorted {
                let c0 = projector.project(Self.polygonCentroid(Self.bayPolygonPoints(for: $0)), zMeters: 0)
                let c1 = projector.project(Self.polygonCentroid(Self.bayPolygonPoints(for: $1)), zMeters: 0)
                return c0.y < c1.y
            }
        } else {
            orderedBays = venue.stationBays
        }

        for bay in orderedBays {
            let isActive = activeStationNumber == bay.stationNumber
            let isCompleted = snapshot.completedStationNumbers.contains(bay.stationNumber)
            let isSelected = selectedStationNumber == bay.stationNumber && !isActive

            let fillColor: Color
            let sideColor: Color
            let borderColor: Color
            let borderWidth: CGFloat

            if isActive {
                fillColor = accent.opacity(0.26)
                sideColor = accent.opacity(0.24)
                borderColor = Self.stationHighlightYellow
                borderWidth = 1.8
            } else if isSelected {
                fillColor = accent.opacity(0.16)
                sideColor = accent.opacity(0.16)
                borderColor = Self.stationHighlightYellow.opacity(0.82)
                borderWidth = 1.4
            } else if isCompleted {
                fillColor = accent.opacity(0.08)
                sideColor = accent.opacity(0.10)
                borderColor = accent.opacity(0.45)
                borderWidth = 1.0
            } else {
                fillColor = Self.stationUpcomingFill
                sideColor = Color(red: 0.06, green: 0.07, blue: 0.10)
                borderColor = Color.white.opacity(0.24)
                borderWidth = 1.0
            }

            let zTop: CGFloat = projector.is3DMode
                ? (isActive ? 4.0 : (isSelected ? 2.8 : 1.8))
                : 0

            let polyPoints = Self.bayPolygonPoints(for: bay)

            if projector.is3DMode, polyPoints.count >= 3 {
                let baseCorners = polyPoints.map { projector.project($0, zMeters: 0) }
                let topCorners = polyPoints.map { projector.project($0, zMeters: zTop) }
                for idx in 0..<polyPoints.count {
                    let next = (idx + 1) % polyPoints.count
                    let sideFace = projector.polygonPath(from: [
                        baseCorners[idx],
                        baseCorners[next],
                        topCorners[next],
                        topCorners[idx]
                    ])
                    context.fill(sideFace, with: .color(sideColor))
                    context.stroke(sideFace, with: .color(borderColor.opacity(0.38)), lineWidth: 0.65)
                }
            }

            let topPath = projector.polygonPath(for: polyPoints, zMeters: zTop)
            context.fill(topPath, with: .color(fillColor))
            context.stroke(
                topPath,
                with: .color(borderColor),
                style: StrokeStyle(lineWidth: borderWidth, lineJoin: .round)
            )

            drawApparatusMarkings(
                for: bay,
                polygon: polyPoints,
                zTop: zTop,
                isActive: isActive,
                accent: accent,
                projector: projector,
                context: &context
            )

            if isActive {
                let entryPt = projector.project(bay.entryPoint, zMeters: zTop)
                let exitPt = projector.project(bay.exitPoint, zMeters: zTop)
                context.fill(
                    Path(ellipseIn: CGRect(x: entryPt.x - 2, y: entryPt.y - 2, width: 4, height: 4)),
                    with: .color(Color(DesignTokens.Color.inArchAccent))
                )
                context.fill(
                    Path(ellipseIn: CGRect(x: exitPt.x - 2, y: exitPt.y - 2, width: 4, height: 4)),
                    with: .color(Color(DesignTokens.Color.outArchAccent))
                )
            }

            drawStationTypography(
                for: bay,
                polygon: polyPoints,
                zTop: zTop,
                isActive: isActive,
                isCompleted: isCompleted,
                accent: accent,
                projector: projector,
                context: &context
            )
        }
    }

    private func drawStationTypography(
        for bay: StationBayLayout,
        polygon: [VenuePoint],
        zTop: CGFloat,
        isActive: Bool,
        isCompleted: Bool,
        accent: Color,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        let centroid = Self.polygonCentroid(polygon)
        let centerPt = projector.project(centroid, zMeters: zTop)
        let bayBounds = projector.projectedBounds(for: polygon, zMeters: zTop)

        let numberPrefix = String(format: "%02d", bay.stationNumber)
        let indexText = (isCompleted && bayBounds.width >= 26) ? "\(numberPrefix)✓" : numberPrefix
        let numberColor: Color = isActive
            ? Self.stationHighlightYellow
            : (isCompleted ? accent.opacity(0.88) : Color(DesignTokens.Color.textSecondary))
        let labelColor: Color = isActive
            ? .white
            : (isCompleted ? .white.opacity(0.86) : Color.white.opacity(0.78))

        let fullLabel = Self.stationLabel(for: bay.kind)
        let isTallNarrow2D = !projector.is3DMode
            && bayBounds.height > bayBounds.width * 1.45
            && bayBounds.width < 34

        if isTallNarrow2D {
            // Stack number near top edge and center rotated station label in remaining height so tall narrow bays never collide
            let numLabel = Text(indexText)
                .font(.system(size: 6.2, weight: .bold, design: .monospaced))
                .foregroundStyle(numberColor)
            let numberY = bayBounds.minY + min(max(bayBounds.height * 0.14, 6.0), 9.5)
            context.draw(
                context.resolve(numLabel),
                at: CGPoint(x: centerPt.x, y: numberY),
                anchor: .center
            )

            let labelFontSize: CGFloat = bayBounds.height < 48 ? 5.4 : 6.2
            let rotatedLabel = Text(fullLabel)
                .font(.system(size: labelFontSize, weight: .heavy, design: .monospaced))
                .foregroundStyle(labelColor)

            let rotatedCenterY = (numberY + 5.5 + bayBounds.maxY) * 0.5
            context.drawLayer { layerContext in
                layerContext.translateBy(x: centerPt.x, y: rotatedCenterY)
                layerContext.rotate(by: .degrees(-90))
                layerContext.draw(layerContext.resolve(rotatedLabel), at: .zero, anchor: .center)
            }
            return
        }

        let compactHeight = bayBounds.height < 26
        let compactWidth = bayBounds.width < 46
        let numSize: CGFloat = compactHeight ? 6.2 : 7.2
        let codeSize: CGFloat = compactWidth ? (compactHeight ? 5.6 : 6.2) : (compactHeight ? 6.4 : 7.0)

        let displayLabel: String
        if compactWidth, fullLabel.contains(" "), bayBounds.height >= 26 {
            displayLabel = fullLabel.replacingOccurrences(of: " ", with: "\n")
        } else {
            displayLabel = fullLabel
        }

        let isMultiline = displayLabel.contains("\n")
        let yOffset: CGFloat = compactHeight ? 3.5 : (isMultiline ? 7.0 : 4.8)

        let topLabel = Text(indexText)
            .font(.system(size: numSize, weight: .bold, design: .monospaced))
            .foregroundStyle(numberColor)
        context.draw(
            context.resolve(topLabel),
            at: CGPoint(x: centerPt.x, y: centerPt.y - yOffset),
            anchor: .center
        )

        let lines = displayLabel.components(separatedBy: "\n")
        if lines.count == 2 {
            let line1 = Text(lines[0])
                .font(.system(size: codeSize, weight: .heavy, design: .monospaced))
                .foregroundStyle(labelColor)
            let line2 = Text(lines[1])
                .font(.system(size: codeSize, weight: .heavy, design: .monospaced))
                .foregroundStyle(labelColor)
            context.draw(context.resolve(line1), at: CGPoint(x: centerPt.x, y: centerPt.y + 0.5), anchor: .center)
            context.draw(context.resolve(line2), at: CGPoint(x: centerPt.x, y: centerPt.y + codeSize + 1.5), anchor: .center)
        } else {
            let codeLabel = Text(displayLabel)
                .font(.system(size: codeSize, weight: .heavy, design: .monospaced))
                .foregroundStyle(labelColor)
            context.draw(
                context.resolve(codeLabel),
                at: CGPoint(x: centerPt.x, y: centerPt.y + yOffset),
                anchor: .center
            )
        }
    }

    private func drawApparatusMarkings(
        for bay: StationBayLayout,
        polygon: [VenuePoint],
        zTop: CGFloat,
        isActive: Bool,
        accent: Color,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        let lineColor = Color.white.opacity(isActive ? 0.28 : 0.11)

        // Map local (u, v) in [0, 1]^2 into the exact bay polygon (supports rotated / angled bays).
        func localPoint(_ u: Double, _ v: Double) -> VenuePoint {
            if polygon.count == 4 {
                let top = polygon[0].interpolated(to: polygon[1], t: u)
                let bottom = polygon[3].interpolated(to: polygon[2], t: u)
                return top.interpolated(to: bottom, t: v)
            }
            let r = bay.rect
            let center = Self.polygonCentroid(polygon)
            let dx = (u - 0.5) * r.width
            let dy = (v - 0.5) * r.height
            let rad = bay.headingDegrees * .pi / 180.0
            let rx = dx * cos(rad) - dy * sin(rad)
            let ry = dx * sin(rad) + dy * cos(rad)
            return VenuePoint(x: center.x + rx, y: center.y + ry)
        }

        let uAxisLen: CGFloat
        let vAxisLen: CGFloat
        if polygon.count >= 4 {
            let p0 = projector.project(polygon[0], zMeters: zTop)
            let p1 = projector.project(polygon[1], zMeters: zTop)
            let p3 = projector.project(polygon[3], zMeters: zTop)
            uAxisLen = hypot(p1.x - p0.x, p1.y - p0.y)
            vAxisLen = hypot(p3.x - p0.x, p3.y - p0.y)
        } else {
            uAxisLen = CGFloat(bay.rect.width)
            vAxisLen = CGFloat(bay.rect.height)
        }
        let uIsPrimary = uAxisLen >= vAxisLen

        switch bay.motionStyle {
        case .shuttleLane:
            var lanes = Path()
            if uIsPrimary {
                for frac in [0.25, 0.50, 0.75] {
                    lanes.move(to: projector.project(localPoint(0.12, frac), zMeters: zTop))
                    lanes.addLine(to: projector.project(localPoint(0.88, frac), zMeters: zTop))
                }
            } else {
                for frac in [0.25, 0.50, 0.75] {
                    lanes.move(to: projector.project(localPoint(frac, 0.12), zMeters: zTop))
                    lanes.addLine(to: projector.project(localPoint(frac, 0.88), zMeters: zTop))
                }
            }
            context.stroke(lanes, with: .color(lineColor), lineWidth: 0.7)

        case .carryLoop:
            let loopPts = [
                localPoint(0.18, 0.18),
                localPoint(0.82, 0.18),
                localPoint(0.82, 0.82),
                localPoint(0.18, 0.82)
            ]
            let loopPath = projector.polygonPath(for: loopPts, zMeters: zTop)
            context.stroke(
                loopPath,
                with: .color(accent.opacity(isActive ? 0.55 : 0.22)),
                style: StrokeStyle(lineWidth: 0.85, dash: [3, 2])
            )

        case .ergRow:
            var ticks = Path()
            let count = 6
            if uIsPrimary {
                for i in 0..<count {
                    let uFrac = 0.16 + 0.68 * (Double(i) / Double(count - 1))
                    ticks.move(to: projector.project(localPoint(uFrac, 0.18), zMeters: zTop))
                    ticks.addLine(to: projector.project(localPoint(uFrac, 0.36), zMeters: zTop))
                }
            } else {
                for i in 0..<count {
                    let vFrac = 0.16 + 0.68 * (Double(i) / Double(count - 1))
                    ticks.move(to: projector.project(localPoint(0.18, vFrac), zMeters: zTop))
                    ticks.addLine(to: projector.project(localPoint(0.36, vFrac), zMeters: zTop))
                }
            }
            context.stroke(ticks, with: .color(lineColor), lineWidth: 0.9)

        case .targetRig:
            var rigBar = Path()
            if uIsPrimary {
                rigBar.move(to: projector.project(localPoint(0.18, 0.22), zMeters: zTop))
                rigBar.addLine(to: projector.project(localPoint(0.82, 0.22), zMeters: zTop))
                for frac in [0.25, 0.42, 0.58, 0.75] {
                    let pt = projector.project(localPoint(frac, 0.22), zMeters: zTop)
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - 1.3, y: pt.y - 1.3, width: 2.6, height: 2.6)),
                        with: .color(accent.opacity(isActive ? 0.9 : 0.45))
                    )
                }
            } else {
                rigBar.move(to: projector.project(localPoint(0.22, 0.18), zMeters: zTop))
                rigBar.addLine(to: projector.project(localPoint(0.22, 0.82), zMeters: zTop))
                for frac in [0.25, 0.42, 0.58, 0.75] {
                    let pt = projector.project(localPoint(0.22, frac), zMeters: zTop)
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - 1.3, y: pt.y - 1.3, width: 2.6, height: 2.6)),
                        with: .color(accent.opacity(isActive ? 0.9 : 0.45))
                    )
                }
            }
            context.stroke(rigBar, with: .color(accent.opacity(isActive ? 0.65 : 0.28)), lineWidth: 1.1)
        }

        // Subtle directional movement arrow along entry -> exit flow
        let entryScreen = projector.project(bay.entryPoint, zMeters: zTop)
        let exitScreen = projector.project(bay.exitPoint, zMeters: zTop)
        let dx = exitScreen.x - entryScreen.x
        let dy = exitScreen.y - entryScreen.y
        let flowLen = hypot(dx, dy)
        if flowLen > 6 {
            let arrowAngle = atan2(dy, dx)
            let anchor = projector.project(localPoint(0.84, 0.84), zMeters: zTop)
            let tip = CGPoint(x: anchor.x + cos(arrowAngle) * 2.2, y: anchor.y + sin(arrowAngle) * 2.2)
            let left = CGPoint(
                x: anchor.x - cos(arrowAngle) * 1.6 + sin(arrowAngle) * 1.8,
                y: anchor.y - sin(arrowAngle) * 1.6 - cos(arrowAngle) * 1.8
            )
            let right = CGPoint(
                x: anchor.x - cos(arrowAngle) * 1.6 - sin(arrowAngle) * 1.8,
                y: anchor.y - sin(arrowAngle) * 1.6 + cos(arrowAngle) * 1.8
            )
            var arrowPath = Path()
            arrowPath.move(to: left)
            arrowPath.addLine(to: tip)
            arrowPath.addLine(to: right)
            context.stroke(
                arrowPath,
                with: .color(Color.white.opacity(isActive ? 0.65 : 0.28)),
                style: StrokeStyle(lineWidth: 1.0, lineCap: .round, lineJoin: .round)
            )
        }
    }

    // Layer 6 — Official HYROX Yellow Gate Blocks + Hydration & Medic
    private func drawGatesHydrationAndMedic(
        venue: HyroxVenue,
        snapshot: VenueSimulationSnapshot,
        projector: ArenaProjector,
        canvasRect: CGRect,
        context: inout GraphicsContext
    ) {
        let gateSpecs: [(
            ancillaryKind: VenueAncillaryKind,
            archKind: VenueArchKind,
            fallbackPoint: VenuePoint,
            label: String,
            color: Color
        )] = [
            (.startTunnel, .startTunnel, venue.startTunnelPoint, "START", Self.gateYellow),
            (.inArch, .inArch, venue.inArchPoint, "IN", Self.gateYellow),
            (.outArch, .outArch, venue.outArchPoint, "OUT", Self.gateYellow),
            (.wallBallArch, .wallBallInArch, venue.wallBallInArchPoint, "WB IN", Self.wallBallGateLimeGold),
            (.finishArch, .finishArch, venue.finishArchPoint, "FINISH", Self.gateYellow)
        ]

        var placedFallbackRects: [CGRect] = []
        let safeCanvas = canvasRect.insetBy(dx: 6, dy: 6)

        for spec in gateSpecs {
            let isHighlighted = snapshot.highlightedArch == spec.archKind
            let matchingZones = venue.ancillaryZones.filter {
                $0.kind == spec.ancillaryKind && $0.polygon.count >= 3
            }

            if spec.ancillaryKind == .wallBallArch,
               matchingZones.isEmpty,
               venue.wallBallInArchPoint.distance(to: venue.inArchPoint) < 0.035 {
                continue
            }

            if !matchingZones.isEmpty {
                for zone in matchingZones {
                    let zGate: CGFloat = projector.is3DMode ? 1.4 : 0
                    if projector.is3DMode {
                        let basePts = zone.polygon.map { projector.project($0, zMeters: 0) }
                        let topPts = zone.polygon.map { projector.project($0, zMeters: zGate) }
                        for idx in 0..<zone.polygon.count {
                            let next = (idx + 1) % zone.polygon.count
                            let side = projector.polygonPath(from: [basePts[idx], basePts[next], topPts[next], topPts[idx]])
                            context.fill(side, with: .color(spec.color.opacity(0.45)))
                        }
                    }

                    let gatePath = projector.polygonPath(for: zone.polygon, zMeters: zGate)
                    if isHighlighted {
                        context.stroke(
                            gatePath,
                            with: .color(spec.color.opacity(0.42)),
                            style: StrokeStyle(lineWidth: 5.5, lineJoin: .round)
                        )
                    }

                    context.fill(gatePath, with: .color(spec.color))
                    context.stroke(
                        gatePath,
                        with: .color(isHighlighted ? .white : Color.black.opacity(0.55)),
                        style: StrokeStyle(lineWidth: isHighlighted ? 1.3 : 0.8, lineJoin: .round)
                    )

                    let bounds = projector.projectedBounds(for: zone.polygon, zMeters: zGate)
                    let centroid = projector.project(Self.polygonCentroid(zone.polygon), zMeters: zGate)
                    let displayText = zone.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? spec.label
                        : Self.canonicalGateText(for: spec.ancillaryKind, fallback: spec.label)

                    let text = Text(displayText)
                        .font(.system(size: isHighlighted ? 6.8 : 6.0, weight: .heavy, design: .monospaced))
                        .foregroundStyle(Color.black)

                    if bounds.height > bounds.width * 1.4 && bounds.width < 18 {
                        context.drawLayer { layerContext in
                            layerContext.translateBy(x: centroid.x, y: centroid.y)
                            layerContext.rotate(by: .degrees(-90))
                            layerContext.draw(layerContext.resolve(text), at: .zero, anchor: .center)
                        }
                    } else if bounds.width >= 12 && bounds.height >= 8 {
                        context.draw(context.resolve(text), at: centroid, anchor: .center)
                    } else {
                        // Tiny polygon: render crisp yellow badge centered over the gate
                        let pillW = CGFloat(displayText.count) * 4.8 + 7.0
                        let pillH: CGFloat = 11.5
                        let pillRect = CGRect(
                            x: centroid.x - pillW * 0.5,
                            y: centroid.y - pillH * 0.5,
                            width: pillW,
                            height: pillH
                        )
                        let pill = Path(roundedRect: pillRect, cornerRadius: 3)
                        context.fill(pill, with: .color(spec.color))
                        context.draw(context.resolve(text), at: centroid, anchor: .center)
                    }
                }
            } else {
                // Fallback clean #FFE600 block at arch point
                drawFallbackGateBlock(
                    archPoint: spec.fallbackPoint,
                    label: spec.label,
                    color: spec.color,
                    isHighlighted: isHighlighted,
                    projector: projector,
                    safeCanvas: safeCanvas,
                    placedRects: &placedFallbackRects,
                    context: &context
                )
            }
        }

        // Hydration Points (tiny cyan water-drop dots)
        let hydroPoints = venue.hydrationPoints.isEmpty ? [venue.hydrationPoint] : venue.hydrationPoints
        let hydroColor = Color(DesignTokens.Color.inArchAccent)
        for point in hydroPoints {
            let pt = projector.project(point, zMeters: 0)
            context.fill(
                Path(ellipseIn: CGRect(x: pt.x - 3.0, y: pt.y - 3.0, width: 6.0, height: 6.0)),
                with: .color(hydroColor.opacity(0.28))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: pt.x - 1.9, y: pt.y - 1.9, width: 3.8, height: 3.8)),
                with: .color(hydroColor)
            )
            context.fill(
                Path(ellipseIn: CGRect(x: pt.x - 0.8, y: pt.y - 1.1, width: 1.4, height: 1.4)),
                with: .color(.white.opacity(0.85))
            )
        }

        // Medic Points (tiny white '+' medic squares)
        for point in venue.medicPoints {
            let pt = projector.project(point, zMeters: 0)
            let boxRect = CGRect(x: pt.x - 3.4, y: pt.y - 3.4, width: 6.8, height: 6.8)
            let boxPath = Path(roundedRect: boxRect, cornerRadius: 1.5)
            context.fill(boxPath, with: .color(Color(red: 22.0 / 255.0, green: 26.0 / 255.0, blue: 34.0 / 255.0)))
            context.stroke(boxPath, with: .color(.white.opacity(0.88)), lineWidth: 0.8)

            var plus = Path()
            plus.move(to: CGPoint(x: pt.x - 1.8, y: pt.y))
            plus.addLine(to: CGPoint(x: pt.x + 1.8, y: pt.y))
            plus.move(to: CGPoint(x: pt.x, y: pt.y - 1.8))
            plus.addLine(to: CGPoint(x: pt.x, y: pt.y + 1.8))
            context.stroke(plus, with: .color(.white), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
        }
    }

    private func drawFallbackGateBlock(
        archPoint: VenuePoint,
        label: String,
        color: Color,
        isHighlighted: Bool,
        projector: ArenaProjector,
        safeCanvas: CGRect,
        placedRects: inout [CGRect],
        context: inout GraphicsContext
    ) {
        let baseAnchor = projector.project(archPoint, zMeters: 0)
        let scale: CGFloat = isHighlighted ? 1.12 : 1.0
        let pillWidth: CGFloat = (CGFloat(label.count) * 4.9 + 10.0) * scale
        let pillHeight: CGFloat = 12.5 * scale

        let stemTop: CGPoint
        let candidateOffsets: [CGPoint]
        if projector.is3DMode {
            stemTop = projector.project(archPoint, zMeters: 10.0)
            candidateOffsets = [
                CGPoint(x: 0, y: -9),
                CGPoint(x: 0, y: -22),
                CGPoint(x: -26, y: -12),
                CGPoint(x: 26, y: -12),
                CGPoint(x: 0, y: 12)
            ]
        } else {
            stemTop = baseAnchor
            let preferBelow = baseAnchor.y - 18.0 < safeCanvas.minY + 10.0
            candidateOffsets = preferBelow
                ? [
                    CGPoint(x: 0, y: 14),
                    CGPoint(x: 0, y: -14),
                    CGPoint(x: -26, y: 14),
                    CGPoint(x: 26, y: 14)
                ]
                : [
                    CGPoint(x: 0, y: -14),
                    CGPoint(x: 0, y: 14),
                    CGPoint(x: -26, y: -14),
                    CGPoint(x: 26, y: -14)
                ]
        }

        var chosenRect = CGRect.zero
        for (idx, offset) in candidateOffsets.enumerated() {
            let rawCenter = CGPoint(x: stemTop.x + offset.x, y: stemTop.y + offset.y)
            let clampedCenter = CGPoint(
                x: min(max(rawCenter.x, safeCanvas.minX + pillWidth * 0.5), safeCanvas.maxX - pillWidth * 0.5),
                y: min(max(rawCenter.y, safeCanvas.minY + pillHeight * 0.5), safeCanvas.maxY - pillHeight * 0.5)
            )
            let candidate = CGRect(
                x: clampedCenter.x - pillWidth * 0.5,
                y: clampedCenter.y - pillHeight * 0.5,
                width: pillWidth,
                height: pillHeight
            )
            let overlaps = placedRects.contains { $0.insetBy(dx: -2, dy: -2).intersects(candidate) }
            if !overlaps || idx == candidateOffsets.count - 1 {
                chosenRect = candidate
                break
            }
        }
        placedRects.append(chosenRect)

        let pillCenter = CGPoint(x: chosenRect.midX, y: chosenRect.midY)
        let stemAttachY = pillCenter.y < baseAnchor.y ? chosenRect.maxY : chosenRect.minY

        context.fill(
            Path(ellipseIn: CGRect(x: baseAnchor.x - 2.3, y: baseAnchor.y - 2.3, width: 4.6, height: 4.6)),
            with: .color(color)
        )

        var stem = Path()
        stem.move(to: baseAnchor)
        if projector.is3DMode {
            stem.addLine(to: stemTop)
        }
        stem.addLine(to: CGPoint(x: pillCenter.x, y: stemAttachY))
        context.stroke(
            stem,
            with: .color(color.opacity(isHighlighted ? 0.95 : 0.65)),
            lineWidth: isHighlighted ? 1.8 : 1.0
        )

        if isHighlighted {
            let glowRect = chosenRect.insetBy(dx: -3, dy: -3)
            context.fill(
                Path(roundedRect: glowRect, cornerRadius: 5),
                with: .color(color.opacity(0.32))
            )
        }

        let pillPath = Path(roundedRect: chosenRect, cornerRadius: 3.5)
        context.fill(pillPath, with: .color(color))
        context.stroke(
            pillPath,
            with: .color(isHighlighted ? .white : Color.black.opacity(0.55)),
            lineWidth: isHighlighted ? 1.3 : 0.8
        )

        let text = Text(label)
            .font(.system(size: isHighlighted ? 6.8 : 6.2, weight: .heavy, design: .monospaced))
            .foregroundStyle(Color.black)
        context.draw(context.resolve(text), at: pillCenter, anchor: .center)
    }

    // Layer 7 — Comet Trail, Athlete Puck, Scale Bar & Direction Stamp
    private func drawCometTrail(
        snapshot: VenueSimulationSnapshot,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        let points = snapshot.trailPoints
        guard points.count >= 2 else { return }

        let zElev: CGFloat = projector.is3DMode ? 3.2 : 0
        let baseColor = Self.trailColor(for: snapshot)
        let segments = points.count - 1
        for idx in 0..<segments {
            let fraction = Double(idx + 1) / Double(segments)
            let p0 = projector.project(points[idx], zMeters: zElev)
            let p1 = projector.project(points[idx + 1], zMeters: zElev)

            var segPath = Path()
            segPath.move(to: p0)
            segPath.addLine(to: p1)

            context.stroke(
                segPath,
                with: .color(baseColor.opacity(0.08 + 0.78 * fraction)),
                style: StrokeStyle(lineWidth: 1.4 + 2.2 * fraction, lineCap: .round)
            )
        }
    }

    private func drawAthletePuck(
        snapshot: VenueSimulationSnapshot,
        projector: ArenaProjector,
        context: inout GraphicsContext
    ) {
        let zElev: CGFloat = projector.is3DMode ? 3.2 : 0
        let center = projector.project(snapshot.athletePosition, zMeters: zElev)
        let gold = Color(DesignTokens.Color.accent)
        let pulseHaloColor = Self.trailColor(for: snapshot)

        if projector.is3DMode {
            let shadow = projector.project(snapshot.athletePosition, zMeters: 0)
            context.fill(
                Path(ellipseIn: CGRect(x: shadow.x - 6, y: shadow.y - 3.5, width: 12, height: 7)),
                with: .color(.black.opacity(0.65))
            )
            var tether = Path()
            tether.move(to: shadow)
            tether.addLine(to: center)
            context.stroke(tether, with: .color(gold.opacity(0.45)), lineWidth: 1.0)
        }

        let haloRadius: CGFloat = 11.5
        context.fill(
            Path(ellipseIn: CGRect(
                x: center.x - haloRadius,
                y: center.y - haloRadius,
                width: haloRadius * 2,
                height: haloRadius * 2
            )),
            with: .color(pulseHaloColor.opacity(0.28))
        )

        let coreRadius: CGFloat = 6.0
        context.fill(
            Path(ellipseIn: CGRect(
                x: center.x - coreRadius,
                y: center.y - coreRadius,
                width: coreRadius * 2,
                height: coreRadius * 2
            )),
            with: .color(gold)
        )

        let ringRadius: CGFloat = 4.2
        context.stroke(
            Path(ellipseIn: CGRect(
                x: center.x - ringRadius,
                y: center.y - ringRadius,
                width: ringRadius * 2,
                height: ringRadius * 2
            )),
            with: .color(.white),
            lineWidth: 1.5
        )

        let ahead = VenuePoint(
            x: snapshot.athletePosition.x + cos(snapshot.headingRadians) * 0.025,
            y: snapshot.athletePosition.y + sin(snapshot.headingRadians) * 0.025
        )
        let aheadScreen = projector.project(ahead, zMeters: zElev)
        let dx = aheadScreen.x - center.x
        let dy = aheadScreen.y - center.y
        let len = hypot(dx, dy)
        let noseOffset: CGFloat = 8.0
        let nose: CGPoint
        if len > 0.001 {
            nose = CGPoint(x: center.x + (dx / len) * noseOffset, y: center.y + (dy / len) * noseOffset)
        } else {
            nose = CGPoint(
                x: center.x + cos(snapshot.headingRadians) * noseOffset,
                y: center.y + sin(snapshot.headingRadians) * noseOffset
            )
        }

        var nosePath = Path()
        nosePath.move(to: center)
        nosePath.addLine(to: nose)
        context.stroke(
            nosePath,
            with: .color(.white.opacity(0.92)),
            style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
        )
    }

    private func drawScaleBarAndStamp(
        venue: HyroxVenue,
        projector: ArenaProjector,
        canvasRect: CGRect,
        context: inout GraphicsContext
    ) {
        let gold = Color(DesignTokens.Color.accent)
        let barWidth = projector.scaleBarWidth(forHallWidthMeters: venue.hallWidthMeters)
        let startX = canvasRect.minX + 14
        let baseY = canvasRect.maxY - 12

        var barPath = Path()
        barPath.move(to: CGPoint(x: startX, y: baseY - 3))
        barPath.addLine(to: CGPoint(x: startX, y: baseY))
        barPath.addLine(to: CGPoint(x: startX + barWidth, y: baseY))
        barPath.addLine(to: CGPoint(x: startX + barWidth, y: baseY - 3))
        context.stroke(barPath, with: .color(gold.opacity(0.9)), lineWidth: 1.2)

        let scaleLabel = Text("50M")
            .font(.system(size: 8, weight: .heavy, design: .monospaced))
            .foregroundStyle(gold.opacity(0.9))
        context.draw(
            context.resolve(scaleLabel),
            at: CGPoint(x: startX + barWidth + 5, y: baseY - 1),
            anchor: .leading
        )

        let directionTag = venue.trackDirection == .counterClockwise ? "↺ 반시계" : "↻ 시계"
        let stampText = "\(venue.hallWidthMeters)×\(venue.hallDepthMeters)m · \(directionTag)"
        let stampLabel = Text(stampText)
            .font(.system(size: 8, weight: .bold, design: .monospaced))
            .foregroundStyle(Color.white.opacity(0.62))
        context.draw(
            context.resolve(stampLabel),
            at: CGPoint(x: canvasRect.maxX - 14, y: baseY - 1),
            anchor: .trailing
        )
    }

    // MARK: - Helpers

    private static func bayPolygonPoints(for bay: StationBayLayout) -> [VenuePoint] {
        if bay.polygon.count >= 3 {
            return bay.polygon
        }
        let r = bay.rect
        return [
            VenuePoint(x: r.minX, y: r.minY),
            VenuePoint(x: r.maxX, y: r.minY),
            VenuePoint(x: r.maxX, y: r.maxY),
            VenuePoint(x: r.minX, y: r.maxY)
        ]
    }

    private static func polygonCentroid(_ points: [VenuePoint]) -> VenuePoint {
        guard !points.isEmpty else { return VenuePoint(x: 0.5, y: 0.5) }
        let sum = points.reduce((x: 0.0, y: 0.0)) { acc, pt in
            (acc.x + pt.x, acc.y + pt.y)
        }
        let count = Double(points.count)
        return VenuePoint(x: sum.x / count, y: sum.y / count)
    }

    private static func canonicalGateText(for kind: VenueAncillaryKind, fallback: String) -> String {
        switch kind {
        case .startTunnel: return "START"
        case .inArch: return "IN"
        case .outArch: return "OUT"
        case .wallBallArch: return "WB IN"
        case .finishArch: return "FINISH"
        default: return fallback
        }
    }

    private static func trailColor(for snapshot: VenueSimulationSnapshot) -> Color {
        if snapshot.isFinished {
            return Color(DesignTokens.Color.accent)
        }
        switch snapshot.activeSpan.type {
        case .run:
            return Color(DesignTokens.Color.runAccent)
        case .roxZone:
            return Color(DesignTokens.Color.roxZoneAccent)
        case .station:
            return Color(DesignTokens.Color.accent)
        }
    }

    static func stationLabel(for kind: StationKind) -> String {
        switch kind {
        case .skiErg: return "SKIERG"
        case .sledPush: return "SLED PUSH"
        case .sledPull: return "SLED PULL"
        case .burpeeBroadJumps: return "BURPEE BJ"
        case .rowing: return "ROWING"
        case .farmersCarry: return "FARMERS"
        case .sandbagLunges: return "LUNGES"
        case .wallBalls: return "WALL BALL"
        case .custom(let name): return String(name.prefix(9)).uppercased()
        }
    }

    static func shortCode(for kind: StationKind) -> String {
        switch kind {
        case .skiErg: return "SKI"
        case .sledPush: return "PUSH"
        case .sledPull: return "PULL"
        case .burpeeBroadJumps: return "BBJ"
        case .rowing: return "ROW"
        case .farmersCarry: return "FARM"
        case .sandbagLunges: return "LUNG"
        case .wallBalls: return "WB"
        case .custom(let name): return String(name.prefix(4)).uppercased()
        }
    }
}
