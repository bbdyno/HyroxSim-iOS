//
//  VenueSimulationTests.swift
//  HyroxKitTests
//
//  Created by bbdyno on 12/7/26.
//

import XCTest
@testable import HyroxCore

final class VenueSimulationTests: XCTestCase {

    // MARK: - VenueCatalog & Official v2 Geometry Validation

    func testAllCatalogVenuesHaveValidGeometryAndOfficialStations() throws {
        XCTAssertGreaterThanOrEqual(VenueCatalog.all.count, 80)
        XCTAssertGreaterThanOrEqual(VenueCatalog.officialVenues.count, 20)
        XCTAssertEqual(VenueCatalog.officialVenues.count, 23)
        XCTAssertEqual(VenueCatalog.all.count, 85)

        // Ordering: seoul-kintex (0), incheon-convensia (1), other official maps, then estimated venues
        XCTAssertEqual(VenueCatalog.all[0].id, "seoul-kintex")
        XCTAssertEqual(VenueCatalog.all[1].id, "incheon-convensia")
        let firstEstimatedIndex = VenueCatalog.all.firstIndex { !$0.isOfficialMap }
        if let firstEstimatedIndex {
            XCTAssertEqual(firstEstimatedIndex, VenueCatalog.officialVenues.count)
            XCTAssertTrue(VenueCatalog.all[0..<firstEstimatedIndex].allSatisfy(\.isOfficialMap))
            XCTAssertTrue(VenueCatalog.all[firstEstimatedIndex...].allSatisfy { !$0.isOfficialMap })
        }

        let ids = VenueCatalog.all.map(\.id)
        XCTAssertEqual(Set(ids).count, VenueCatalog.all.count, "Venue IDs must be unique")

        let codes = VenueCatalog.all.map(\.code)
        XCTAssertEqual(Set(codes).count, VenueCatalog.all.count, "Venue codes must be unique")

        for venue in VenueCatalog.all {
            XCTAssertEqual(venue.countryCode.count, 2, "\(venue.id) countryCode must be 2 chars")
            XCTAssertGreaterThan(venue.hallWidthMeters, 0, venue.id)
            XCTAssertGreaterThan(venue.hallDepthMeters, 0, venue.id)
            XCTAssertGreaterThan(venue.aspectRatio, 0.0, venue.id)
            XCTAssertGreaterThan(venue.trackLengthMeters, 0, venue.id)
            XCTAssertGreaterThan(venue.roxZoneTransitMeters, 0, venue.id)
            XCTAssertGreaterThan(venue.trackWidthRatio, 0.0, venue.id)
            XCTAssertGreaterThanOrEqual(venue.cornersPerLap, 4, venue.id)
            XCTAssertGreaterThanOrEqual(venue.outerTrackWaypoints.count, 6, venue.id)

            // Footprint polygon & architectural zones
            XCTAssertGreaterThanOrEqual(venue.hallFootprintPolygon.count, 4, venue.id)
            for vertex in venue.hallFootprintPolygon {
                assertInUnitBounds(vertex, context: "\(venue.id)-footprint")
            }
            XCTAssertTrue((2...5).contains(venue.hallZones.count), "\(venue.id) hallZones count")
            for zone in venue.hallZones {
                assertRectInUnitBounds(zone.rect, context: "\(venue.id)-zone-\(zone.id)")
            }

            // Official 8-run distance & sighting rules (official HYROX 8,700m total = 8 runs + 16 Roxzone walks)
            XCTAssertEqual(venue.runDistancesMeters.count, 8, venue.id)
            let totalRunMeters = venue.runDistancesMeters.reduce(0, +)
            XCTAssertTrue((7400...8500).contains(totalRunMeters), "\(venue.id) total run meters: \(totalRunMeters)")

            XCTAssertEqual(venue.inArchSightings.count, 8, venue.id)
            for runIdx in 1...8 {
                let sighting = venue.inArchSighting(forRunIndex: runIdx)
                XCTAssertGreaterThanOrEqual(sighting, 1, venue.id)
                XCTAssertEqual(venue.inArchPassesBeforeEntry(forRunIndex: runIdx), max(sighting - 1, 0), venue.id)
                XCTAssertEqual(venue.usesWallBallArch(forRunIndex: runIdx), runIdx == 8, venue.id)
            }

            XCTAssertGreaterThan(venue.run1Laps, 0.0, venue.id)
            XCTAssertGreaterThan(venue.standardRunLaps, 0.0, venue.id)
            if venue.id == "london-excel" {
                XCTAssertEqual(venue.run1Laps, 1.0, accuracy: 0.001, venue.id)
                XCTAssertEqual(venue.standardRunLaps, 1.0, accuracy: 0.001, venue.id)
                XCTAssertEqual(venue.inArchPassesBeforeEntry(forRunIndex: 1), 0, venue.id)
                XCTAssertEqual(venue.inArchPassesBeforeEntry(forRunIndex: 2), 0, venue.id)
            }

            // Outer track waypoints inside 0.0...1.0 and inside footprint polygon
            for waypoint in venue.outerTrackWaypoints {
                assertInUnitBounds(waypoint, context: "\(venue.id)-track")
                XCTAssertTrue(
                    polygonContains(venue.hallFootprintPolygon, point: waypoint),
                    "\(venue.id) track waypoint \(waypoint) outside footprint"
                )
            }

            // Landmark points inside 0.0...1.0 and inside footprint polygon
            for point in [
                venue.startTunnelPoint,
                venue.inArchPoint,
                venue.outArchPoint,
                venue.wallBallInArchPoint,
                venue.finishArchPoint,
                venue.hydrationPoint
            ] {
                assertInUnitBounds(point, context: "\(venue.id)-landmark")
                XCTAssertTrue(
                    polygonContains(venue.hallFootprintPolygon, point: point),
                    "\(venue.id) landmark \(point) outside footprint"
                )
            }

            // RoxZone, hydration, medic, and ancillary zones
            assertRectInUnitBounds(venue.roxZoneRect, context: venue.id)
            XCTAssertFalse(venue.roxZonePolygons.isEmpty, venue.id)
            XCTAssertFalse(venue.hydrationPoints.isEmpty, venue.id)
            XCTAssertFalse(venue.ancillaryZones.isEmpty, venue.id)
            for poly in venue.roxZonePolygons {
                XCTAssertGreaterThanOrEqual(poly.count, 3, venue.id)
                for pt in poly {
                    assertInUnitBounds(pt, context: "\(venue.id)-roxPoly")
                }
            }
            for anc in venue.ancillaryZones {
                XCTAssertGreaterThanOrEqual(anc.polygon.count, 3, "\(venue.id)-\(anc.kind.rawValue)")
                for pt in anc.polygon {
                    assertInUnitBounds(pt, context: "\(venue.id)-anc-\(anc.kind.rawValue)")
                }
            }

            // 8 official station bays in 1...8 order, non-overlapping and inside footprint
            XCTAssertEqual(venue.stationBays.count, 8, venue.id)
            XCTAssertEqual(venue.stationBays.map(\.stationNumber), Array(1...8), venue.id)
            XCTAssertEqual(venue.stationBays.map(\.kind), StationKind.standardOrder, venue.id)

            for bay in venue.stationBays {
                assertRectInUnitBounds(bay.rect, context: "\(venue.id)-\(bay.id)")
                assertInUnitBounds(bay.entryPoint, context: "\(venue.id)-\(bay.id)-entry")
                assertInUnitBounds(bay.exitPoint, context: "\(venue.id)-\(bay.id)-exit")
                XCTAssertGreaterThanOrEqual(bay.polygon.count, 4, "\(venue.id)-\(bay.id)-polygon")
                XCTAssertGreaterThanOrEqual(bay.pathIn.count, 2, "\(venue.id)-\(bay.id)-pathIn")
                XCTAssertGreaterThanOrEqual(bay.pathOut.count, 2, "\(venue.id)-\(bay.id)-pathOut")
                for corner in rectCorners(bay.rect) {
                    XCTAssertTrue(
                        polygonContains(venue.hallFootprintPolygon, point: corner),
                        "\(venue.id) bay \(bay.id) corner \(corner) outside footprint"
                    )
                }
                XCTAssertEqual(venue.bay(for: bay.kind), bay)
            }

            for i in 0..<venue.stationBays.count {
                for j in (i + 1)..<venue.stationBays.count {
                    let a = venue.stationBays[i]
                    let b = venue.stationBays[j]
                    XCTAssertFalse(
                        rectsOverlap(a.rect, b.rect),
                        "\(venue.id) bays \(a.stationNumber) and \(b.stationNumber) overlap"
                    )
                }
            }

            XCTAssertNil(venue.bay(for: .custom(name: "Custom")))

            // Codable round-trip
            let data = try JSONEncoder().encode(venue)
            let decoded = try JSONDecoder().decode(HyroxVenue.self, from: data)
            XCTAssertEqual(decoded, venue)
        }
    }

    func testOfficialMapsSeoulIncheonAndValenciaSpecs() throws {
        // 1. Seoul (KINTEX) Official Map
        let seoul = try XCTUnwrap(VenueCatalog.venue(withId: "seoul-kintex"))
        XCTAssertEqual(seoul.defaultName, "HYROX Seoul (KINTEX)")
        XCTAssertTrue(seoul.isOfficialMap)
        XCTAssertEqual(seoul.trackDirection, .counterClockwise)
        XCTAssertEqual(seoul.inArchSightings, [2, 2, 2, 2, 2, 2, 2, 2])
        XCTAssertEqual(seoul.stationBays.count, 8)
        for idx in 0..<(seoul.stationBays.count - 1) {
            XCTAssertLessThan(
                seoul.stationBays[idx].rect.minX,
                seoul.stationBays[idx + 1].rect.minX,
                "KINTEX stations must be arranged left-to-right at index \(idx)"
            )
        }
        let seoulKinds = Set(seoul.ancillaryZones.map(\.kind))
        for expectedKind in [
            VenueAncillaryKind.startTunnel,
            .inArch,
            .outArch,
            .finishArch,
            .ceremonyStage,
            .bridgeCrossing
        ] {
            XCTAssertTrue(seoulKinds.contains(expectedKind), "KINTEX missing ancillary kind \(expectedKind)")
        }

        // 2. Incheon (Songdo ConvensiA) Official Map
        let incheon = try XCTUnwrap(VenueCatalog.venue(withId: "incheon-convensia"))
        XCTAssertTrue(incheon.isOfficialMap)
        XCTAssertEqual(incheon.trackDirection, .counterClockwise)
        XCTAssertEqual(incheon.inArchSightings, [3, 3, 3, 3, 3, 3, 3, 3])

        // 3. Valencia Official Map (clockwise track direction)
        let valencia = try XCTUnwrap(VenueCatalog.venue(withId: "valencia-official"))
        XCTAssertTrue(valencia.isOfficialMap)
        XCTAssertEqual(valencia.trackDirection, .clockwise)

        // 4. Taipei Nangang (TaiNEX 1 4F Sky Dome L-N) Official Exact Layout
        let taipei = try XCTUnwrap(VenueCatalog.venue(withId: "taipei-tainex"))
        XCTAssertTrue(taipei.isOfficialMap)
        XCTAssertEqual(taipei.hallWidthMeters, 180)
        XCTAssertEqual(taipei.hallDepthMeters, 126)
        XCTAssertEqual(taipei.trackLengthMeters, 435)
        XCTAssertEqual(taipei.inArchSightings, [3, 3, 3, 3, 3, 3, 3, 3])
        XCTAssertEqual(taipei.roxZoneTransitMeters, 116)
        XCTAssertEqual(taipei.hallFootprintPolygon.count, 4)
        XCTAssertEqual(taipei.inArchPoint.y, taipei.outArchPoint.y, accuracy: 0.01)
        XCTAssertLessThan(taipei.inArchPoint.x, taipei.outArchPoint.x)
        XCTAssertEqual(VenueCatalog.match(eventText: "타이페이 난강전시장").id, "taipei-tainex")
        XCTAssertEqual(VenueCatalog.match(eventText: "南港展覽館").id, "taipei-tainex")
    }

    func testRegionalFilteringAndDistinctArchetypes() {
        XCTAssertEqual(VenueRegion.allCases.count, 6)
        for region in VenueRegion.allCases {
            XCTAssertFalse(VenueCatalog.venues(in: region).isEmpty, "\(region.rawValue) should have venues")
        }

        let totalFromRegions = VenueRegion.allCases.reduce(0) { $0 + VenueCatalog.venues(in: $1).count }
        XCTAssertEqual(totalFromRegions, VenueCatalog.all.count)

        XCTAssertEqual(VenueCatalog.venue(withId: "singapore-national-stadium")?.archetype, .ovalStadium)
        XCTAssertEqual(VenueCatalog.venue(withId: "sydney-showground-dome")?.archetype, .domeHybrid)
        XCTAssertEqual(VenueCatalog.venue(withId: "sydney-showground-dome")?.region, .oceaniaMiddleEast)
        XCTAssertEqual(VenueCatalog.venue(withId: "berlin-tempelhof")?.archetype, .curvedHangar)
        XCTAssertEqual(VenueCatalog.venue(withId: "berlin-tempelhof")?.region, .dach)
        XCTAssertEqual(VenueCatalog.venue(withId: "paris-grand-palais")?.archetype, .cruciformHall)
        XCTAssertEqual(VenueCatalog.venue(withId: "chicago-navy-pier")?.archetype, .narrowPier)
        XCTAssertEqual(VenueCatalog.venue(withId: "new-york-pier-76")?.archetype, .narrowPier)
        XCTAssertEqual(VenueCatalog.venue(withId: "london-excel")?.archetype, .singleLapMega)
        XCTAssertEqual(VenueCatalog.venue(withId: "london-excel")?.region, .ukIreland)

        let compiledTopologies = Set(VenueCatalog.all.map(\.topology))
        XCTAssertEqual(compiledTopologies.count, VenueTopology.allCases.count)
    }

    func testVenueSearchAcrossGlobalQueriesAndRegions() {
        let expectedQueries: [(query: String, expectedId: String)] = [
            ("킨텍스", "seoul-kintex"),
            ("오사카", "intex-osaka"),
            ("함부르크", "hamburg-messe"),
            ("카디프", "cardiff-principality"),
            ("두바이", "dubai-dwtc"),
            ("라스베이거스", "las-vegas-mandalay-bay"),
            ("멜버른", "melbourne-mcec")
        ]

        for (query, expectedId) in expectedQueries {
            let results = VenueCatalog.search(query)
            XCTAssertTrue(
                results.contains { $0.id == expectedId },
                "Expected search('\(query)') to contain \(expectedId), got \(results.map(\.id))"
            )
        }

        XCTAssertEqual(VenueCatalog.search("", in: .dach).count, VenueCatalog.venues(in: .dach).count)
        XCTAssertTrue(VenueCatalog.search("DE", in: .dach).contains { $0.id == "berlin-tempelhof" })
        XCTAssertTrue(VenueCatalog.search("Oval Stadium").contains { $0.id == "singapore-national-stadium" })
        XCTAssertTrue(VenueCatalog.search("HAM").contains { $0.id == "hamburg-messe" })
    }

    func testCustomOverrideStorePersistsEditsTopologySwapAndRemoval() throws {
        let suiteName = "VenueSimulationTests.OverrideStore.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = VenueCustomOverrideStore(defaults: defaults, storageKey: "test.overrides")
        let baseVenue = try XCTUnwrap(VenueCatalog.venue(withId: "incheon-convensia"))

        XCTAssertFalse(store.hasOverride(for: baseVenue.id))
        XCTAssertEqual(store.resolvedVenue(baseVenue), baseVenue)

        // Same-topology lap & sighting override keeps floorplan geometry
        var override = VenueCustomOverride(from: baseVenue)
        override.trackLengthMeters = 500
        override.run1Meters = 1100
        override.run2To7Meters = 980
        override.run8Meters = 1020
        override.run1ArchSighting = 3
        override.run2To7ArchSighting = 2
        override.run8ArchSighting = 2
        store.save(override)

        XCTAssertTrue(store.hasOverride(for: baseVenue.id))
        let sameTopologyResolved = store.resolvedVenue(baseVenue)
        XCTAssertEqual(sameTopologyResolved.topology, baseVenue.topology)
        XCTAssertEqual(sameTopologyResolved.hallFootprintPolygon, baseVenue.hallFootprintPolygon)
        XCTAssertEqual(sameTopologyResolved.trackLengthMeters, 500)
        XCTAssertEqual(sameTopologyResolved.runDistanceMeters(forRunIndex: 1), 1100)
        XCTAssertEqual(sameTopologyResolved.runDistanceMeters(forRunIndex: 2), 980)
        XCTAssertEqual(sameTopologyResolved.runDistanceMeters(forRunIndex: 8), 1020)
        XCTAssertEqual(sameTopologyResolved.inArchSighting(forRunIndex: 1), 3)

        // Topology swap recompiles floorplan geometry while preserving venue identity & overridden distances
        override.topology = .cruciformNave
        store.save(override)

        let swappedResolved = store.resolvedVenue(baseVenue)
        XCTAssertEqual(swappedResolved.id, baseVenue.id)
        XCTAssertEqual(swappedResolved.code, baseVenue.code)
        XCTAssertEqual(swappedResolved.countryCode, baseVenue.countryCode)
        XCTAssertEqual(swappedResolved.topology, .cruciformNave)
        XCTAssertEqual(swappedResolved.archetype, .cruciformHall)
        XCTAssertNotEqual(swappedResolved.hallFootprintPolygon, baseVenue.hallFootprintPolygon)
        XCTAssertEqual(swappedResolved.runDistanceMeters(forRunIndex: 1), 1100)
        XCTAssertEqual(swappedResolved.stationBays.count, 8)
        for waypoint in swappedResolved.outerTrackWaypoints {
            assertInUnitBounds(waypoint, context: "swapped-track")
            XCTAssertTrue(polygonContains(swappedResolved.hallFootprintPolygon, point: waypoint))
        }

        store.removeOverride(for: baseVenue.id)
        XCTAssertFalse(store.hasOverride(for: baseVenue.id))
        XCTAssertEqual(store.resolvedVenue(baseVenue), baseVenue)
    }

    func testBlueprintCompilerDecodesAll85VenuesAndCompilesAll12Topologies() throws {
        let records = VenueBlueprintCompiler.loadBundledGlobalVenues()
        XCTAssertEqual(records.count, 85)

        let dataset = VenueBlueprintDataset(
            schemaVersion: 2,
            datasetVersion: "test",
            officialMapCount: records.filter(\.isOfficialMap).count,
            venueCount: records.count,
            venues: records
        )
        let data = try JSONEncoder().encode(dataset)
        let decodedVenues = try VenueBlueprintCompiler.decodeGlobalVenues(from: data)
        XCTAssertEqual(decodedVenues.count, 85)

        // Verify VenueSimulationPlan.make produces valid 0...1 snapshots across ALL 85 venues
        let template = HyroxPresets.menOpenSingle
        for venue in decodedVenues {
            let plan = VenueSimulationPlan.make(venue: venue, template: template)
            for i in 0..<25 {
                let t = plan.totalDuration * Double(i) / 24.0
                let snap = plan.snapshot(at: t)
                XCTAssertTrue(snap.athletePosition.x.isFinite)
                XCTAssertTrue(snap.athletePosition.y.isFinite)
                assertInUnitBounds(snap.athletePosition, context: "all85-\(venue.id)-\(venue.code)@\(i)")
            }
        }

        for topology in VenueTopology.allCases {
            let record = VenueBlueprintRecord(
                id: "test-\(topology.rawValue)",
                code: "TST",
                defaultName: "Test \(topology.displayName)",
                venueHallName: "Test Hall",
                countryCode: "KR",
                region: .koreaAsia,
                topology: topology,
                hallWidthMeters: 200,
                hallDepthMeters: 100,
                trackLengthMeters: topology == .singleLapBoulevard ? 1000 : 420,
                runDistancesMeters: Array(repeating: 1000, count: 8),
                inArchSightings: Array(repeating: topology == .singleLapBoulevard ? 1 : 2, count: 8),
                roxZoneTransitMeters: 85,
                zoneLabels: ["ZONE A", "ZONE B", "ZONE C"],
                cityKeywords: ["test"]
            )
            let compiled = VenueBlueprintCompiler.compile(record)
            XCTAssertFalse(compiled.isOfficialMap)
            XCTAssertEqual(compiled.trackDirection, .counterClockwise)
            XCTAssertEqual(compiled.topology, topology)
            XCTAssertEqual(compiled.stationBays.count, 8)
            XCTAssertFalse(compiled.ancillaryZones.isEmpty)

            // Every procedural topology must place IN and OUT on the same perimeter straight (same X or same Y)
            let sameHorizontalStraight = abs(compiled.inArchPoint.y - compiled.outArchPoint.y) < 0.03
            let sameVerticalStraight = abs(compiled.inArchPoint.x - compiled.outArchPoint.x) < 0.03
            XCTAssertTrue(
                sameHorizontalStraight || sameVerticalStraight,
                "\(topology.rawValue) IN \(compiled.inArchPoint) and OUT \(compiled.outArchPoint) must sit on the same straight"
            )

            for waypoint in compiled.outerTrackWaypoints {
                assertInUnitBounds(waypoint, context: "\(topology.rawValue)-track")
                XCTAssertTrue(polygonContains(compiled.hallFootprintPolygon, point: waypoint))
            }
            for bay in compiled.stationBays {
                for corner in rectCorners(bay.rect) {
                    XCTAssertTrue(polygonContains(compiled.hallFootprintPolygon, point: corner))
                }
            }
        }
    }

    func testVenueGeometryHelpersAndLapCalculations() throws {
        let a = VenuePoint(x: 0.0, y: 0.0)
        let b = VenuePoint(x: 0.3, y: 0.4)
        XCTAssertEqual(a.distance(to: b), 0.5, accuracy: 0.0001)

        let mid = a.interpolated(to: b, t: 0.5)
        XCTAssertEqual(mid.x, 0.15, accuracy: 0.0001)
        XCTAssertEqual(mid.y, 0.20, accuracy: 0.0001)

        let rect = VenueRect(x: 0.2, y: 0.3, width: 0.4, height: 0.2)
        XCTAssertEqual(rect.minX, 0.2, accuracy: 0.0001)
        XCTAssertEqual(rect.maxX, 0.6, accuracy: 0.0001)
        XCTAssertEqual(rect.minY, 0.3, accuracy: 0.0001)
        XCTAssertEqual(rect.maxY, 0.5, accuracy: 0.0001)
        XCTAssertEqual(rect.center.x, 0.4, accuracy: 0.0001)
        XCTAssertEqual(rect.center.y, 0.4, accuracy: 0.0001)
        XCTAssertTrue(rect.contains(rect.center))
        XCTAssertFalse(rect.contains(VenuePoint(x: 0.1, y: 0.4)))

        let seoul = VenueCatalog.defaultVenue
        XCTAssertEqual(seoul.id, "seoul-kintex")
        XCTAssertEqual(seoul.trackLengthMeters, 465)
        XCTAssertEqual(seoul.lapCount(forRunIndex: 1), 2.0, accuracy: 0.001)
        XCTAssertEqual(seoul.lapCount(forRunIndex: 2), 2.2, accuracy: 0.001)
        XCTAssertEqual(seoul.inArchPassesBeforeEntry(forRunIndex: 1), 1)
        XCTAssertEqual(seoul.inArchPassesBeforeEntry(forRunIndex: 2), 1)

        let incheon = try XCTUnwrap(VenueCatalog.venue(withId: "incheon-convensia"))
        XCTAssertEqual(incheon.trackLengthMeters, 410)
        XCTAssertEqual(incheon.lapCount(forRunIndex: 1), 2.5, accuracy: 0.001)
        XCTAssertEqual(incheon.lapCount(forRunIndex: 2), 2.4, accuracy: 0.001)
        XCTAssertEqual(incheon.inArchPassesBeforeEntry(forRunIndex: 1), 2)
        XCTAssertEqual(incheon.inArchPassesBeforeEntry(forRunIndex: 2), 2)
        XCTAssertEqual(incheon.targetLapDuration(forRunDuration: 240, runIndex: 2), 100, accuracy: 0.001)
    }

    // MARK: - VenueCatalog Matching

    func testVenueCatalogMatchesKeywordsAndFallsBackToDefault() {
        XCTAssertEqual(VenueCatalog.match(eventText: "HYROX Incheon").id, "incheon-convensia")
        XCTAssertEqual(VenueCatalog.match(eventText: "인천").id, "incheon-convensia")
        XCTAssertEqual(VenueCatalog.match(eventText: "송도").id, "incheon-convensia")
        XCTAssertEqual(VenueCatalog.match(eventText: "HYROX Seoul").id, "seoul-kintex")
        XCTAssertEqual(VenueCatalog.match(eventText: "킨텍스").id, "seoul-kintex")
        XCTAssertEqual(VenueCatalog.match(eventText: "부산").id, "busan-bexco")
        XCTAssertEqual(VenueCatalog.match(eventText: "벡스코").id, "busan-bexco")
        XCTAssertEqual(VenueCatalog.match(eventText: "요코하마").id, "yokohama-pacifico")
        XCTAssertEqual(VenueCatalog.match(eventText: "Tokyo").id, "tokyo-bigsight")
        XCTAssertEqual(VenueCatalog.match(eventText: "홍콩").id, "hong-kong-asiaworld-expo")
        XCTAssertEqual(VenueCatalog.match(eventText: "Taipei").id, "taipei-tainex")
        XCTAssertEqual(VenueCatalog.match(eventText: "싱가포르").id, "singapore-national-stadium")
        XCTAssertEqual(VenueCatalog.match(eventText: "시드니").id, "sydney-showground-dome")
        XCTAssertEqual(VenueCatalog.match(eventText: "London").id, "london-excel")
        XCTAssertEqual(VenueCatalog.match(eventText: "HYROX London Olympia").id, "london-olympia")
        XCTAssertEqual(VenueCatalog.match(eventText: "올림피아").id, "london-olympia")
        XCTAssertEqual(VenueCatalog.match(eventText: "베를린").id, "berlin-tempelhof")
        XCTAssertEqual(VenueCatalog.match(eventText: "파리").id, "paris-grand-palais")
        XCTAssertEqual(VenueCatalog.match(eventText: "Chicago").id, "chicago-navy-pier")
        XCTAssertEqual(VenueCatalog.match(eventText: "뉴욕").id, "new-york-pier-76")
        XCTAssertEqual(VenueCatalog.match(eventText: nil).id, VenueCatalog.defaultVenue.id)
        XCTAssertEqual(VenueCatalog.match(eventText: "Unknown Venue").id, VenueCatalog.defaultVenue.id)

        let seoulTarget = RaceTarget(eventName: "Championship", city: "킨텍스", date: Date())
        XCTAssertEqual(VenueCatalog.match(for: seoulTarget).id, "seoul-kintex")

        let yokohamaTarget = RaceTarget(eventName: "HYROX Yokohama 2026", city: nil, date: Date())
        XCTAssertEqual(VenueCatalog.match(for: yokohamaTarget).id, "yokohama-pacifico")

        XCTAssertEqual(VenueCatalog.match(for: nil as RaceTarget?).id, VenueCatalog.defaultVenue.id)
        XCTAssertEqual(VenueCatalog.venue(withId: "london-excel")?.code, "EXL")
        XCTAssertNil(VenueCatalog.venue(withId: "non-existent"))
    }

    // MARK: - Plan Generation, Split Rows & Spatial Sampling

    func testPlanFromMenOpenSingleProduces31MonotonicSpansAndSmoothSnapshots() {
        let template = HyroxPresets.menOpenSingle
        let venue = VenueCatalog.defaultVenue
        let plan = VenueSimulationPlan.make(venue: venue, template: template)

        XCTAssertFalse(plan.isReplay)
        XCTAssertEqual(plan.spans.count, 31)
        XCTAssertEqual(plan.spans.filter { $0.type == .run }.count, 8)
        XCTAssertEqual(plan.spans.filter { $0.type == .station }.count, 8)
        XCTAssertEqual(plan.spans.filter { $0.type == .roxZone }.count, 15)

        // Monotonic contiguous timeline
        var previousEnd: TimeInterval = 0
        for (idx, span) in plan.spans.enumerated() {
            XCTAssertEqual(span.segmentIndex, idx)
            XCTAssertEqual(span.id, idx)
            XCTAssertEqual(span.startTime, previousEnd, accuracy: 0.0001)
            XCTAssertGreaterThan(span.endTime, span.startTime)
            previousEnd = span.endTime
        }
        XCTAssertEqual(plan.totalDuration, previousEnd, accuracy: 0.0001)

        // Verify span metadata for seoul-kintex (defaultVenue)
        XCTAssertEqual(plan.spans[0].displayTitle, "RUN 1")
        XCTAssertEqual(plan.spans[0].runIndex, 1)
        XCTAssertEqual(plan.spans[0].plannedDistanceMeters, 920)
        XCTAssertEqual(plan.spans[0].requiredArchSighting, 2)
        XCTAssertEqual(plan.spans[1].displayTitle, "ROXZONE IN")
        XCTAssertTrue(plan.spans[1].isEnteringStation)
        XCTAssertEqual(plan.spans[1].relatedStationKind, .skiErg)
        XCTAssertEqual(plan.spans[1].plannedDistanceMeters, venue.roxZoneTransitMeters)
        XCTAssertEqual(plan.spans[2].displayTitle, "01 SKIERG")
        XCTAssertEqual(plan.spans[2].stationNumber, 1)
        XCTAssertEqual(plan.spans[3].displayTitle, "ROXZONE OUT")
        XCTAssertFalse(plan.spans[3].isEnteringStation)
        XCTAssertEqual(plan.spans[3].relatedStationKind, .skiErg)

        // Sample 100 timestamps across 0...totalDuration across all catalog venues
        for testVenue in VenueCatalog.all {
            let venuePlan = VenueSimulationPlan.make(venue: testVenue, template: template)
            let steps = 100
            for i in 0..<steps {
                let t = venuePlan.totalDuration * Double(i) / Double(steps - 1)
                let snap = venuePlan.snapshot(at: t)
                XCTAssertTrue(snap.athletePosition.x.isFinite)
                XCTAssertTrue(snap.athletePosition.y.isFinite)
                XCTAssertTrue(snap.headingRadians.isFinite)
                assertInUnitBounds(snap.athletePosition, context: "\(testVenue.id)@\(i)")
                XCTAssertFalse(snap.trailPoints.isEmpty)
                for trailPoint in snap.trailPoints {
                    assertInUnitBounds(trailPoint, context: "\(testVenue.id)-trail@\(i)")
                }
            }

            let startSnap = venuePlan.snapshot(at: 0)
            XCTAssertFalse(startSnap.isFinished)
            XCTAssertEqual(startSnap.highlightedArch, .startTunnel)
            XCTAssertEqual(startSnap.currentRunLap, 1)
            XCTAssertEqual(startSnap.totalRunLaps, testVenue.run1Laps)
            XCTAssertEqual(startSnap.athletePosition.x, testVenue.startTunnelPoint.x, accuracy: 0.001)
            XCTAssertEqual(startSnap.athletePosition.y, testVenue.startTunnelPoint.y, accuracy: 0.001)

            let endSnap = venuePlan.snapshot(at: venuePlan.totalDuration)
            XCTAssertTrue(endSnap.isFinished)
            XCTAssertEqual(endSnap.overallProgress, 1.0, accuracy: 0.0001)
            XCTAssertEqual(endSnap.highlightedArch, .finishArch)
            XCTAssertEqual(endSnap.completedStationNumbers.count, 8)
            XCTAssertEqual(endSnap.completedRunCount, 8)
            XCTAssertEqual(endSnap.athletePosition.x, testVenue.finishArchPoint.x, accuracy: 0.001)
            XCTAssertEqual(endSnap.athletePosition.y, testVenue.finishArchPoint.y, accuracy: 0.001)
        }
    }

    func testRunSplitRowsExactPathRoutingAndWallBallFinish() throws {
        let template = HyroxPresets.menOpenSingle

        let incheon = try XCTUnwrap(VenueCatalog.venue(withId: "incheon-convensia"))
        let incheonPlan = VenueSimulationPlan.make(venue: incheon, template: template)
        let incheonRows = incheonPlan.runSplitRows
        XCTAssertEqual(incheonRows.count, 8)
        XCTAssertEqual(incheonRows[0].distanceMeters, 1030)
        XCTAssertEqual(incheonRows[1].distanceMeters, 995)
        XCTAssertGreaterThan(incheonRows[0].targetDuration, incheonRows[1].targetDuration)
        XCTAssertEqual(incheonRows[0].targetDuration / incheonRows[1].targetDuration, 1030.0 / 995.0, accuracy: 0.001)
        XCTAssertTrue(incheonRows[7].usesWallBallArch)
        XCTAssertFalse(incheonRows[0].usesWallBallArch)

        // London ExCeL: 1st sighting entry
        let excel = try XCTUnwrap(VenueCatalog.venue(withId: "london-excel"))
        let excelPlan = VenueSimulationPlan.make(venue: excel, template: template)
        XCTAssertEqual(excelPlan.runSplitRows.count, 8)
        for row in excelPlan.runSplitRows {
            XCTAssertEqual(row.archSighting, 1)
        }

        // London Olympia: 4th sighting on Runs 1-8
        let olympia = try XCTUnwrap(VenueCatalog.venue(withId: "london-olympia"))
        let olympiaPlan = VenueSimulationPlan.make(venue: olympia, template: template)
        XCTAssertEqual(olympiaPlan.runSplitRows.count, 8)
        for idx in 0..<8 {
            XCTAssertEqual(olympiaPlan.runSplitRows[idx].archSighting, 4)
        }

        // Verify Run 8 end & RoxZone IN before Station 8 highlight .wallBallInArch
        let run8Span = try XCTUnwrap(incheonPlan.spans.first { $0.type == .run && $0.runIndex == 8 })
        let run8EndSnap = incheonPlan.snapshot(at: run8Span.startTime + run8Span.duration * 0.95)
        XCTAssertEqual(run8EndSnap.highlightedArch, .wallBallInArch)

        let run8FinishSnap = incheonPlan.snapshot(at: run8Span.endTime - 0.0001)
        XCTAssertEqual(run8FinishSnap.athletePosition.x, incheon.wallBallInArchPoint.x, accuracy: 0.01)
        XCTAssertEqual(run8FinishSnap.athletePosition.y, incheon.wallBallInArchPoint.y, accuracy: 0.01)

        let rox8InSpan = try XCTUnwrap(incheonPlan.spans.first {
            $0.type == .roxZone && $0.isEnteringStation && $0.relatedStationKind == .wallBalls
        })
        let rox8InMidSnap = incheonPlan.snapshot(at: rox8InSpan.startTime + rox8InSpan.duration * 0.5)
        XCTAssertEqual(rox8InMidSnap.highlightedArch, .wallBallInArch)

        // Verify exact pathIn / pathOut routing on Seoul (KINTEX)
        let seoul = try XCTUnwrap(VenueCatalog.venue(withId: "seoul-kintex"))
        let seoulPlan = VenueSimulationPlan.make(venue: seoul, template: template)
        let bay1 = try XCTUnwrap(seoul.bay(for: .skiErg))
        let rox1InSpan = seoulPlan.spans[1]
        let rox1InStart = seoulPlan.snapshot(at: rox1InSpan.startTime + 0.0001)
        let rox1InEnd = seoulPlan.snapshot(at: rox1InSpan.endTime - 0.0001)
        XCTAssertEqual(rox1InStart.athletePosition.x, bay1.pathIn.first!.x, accuracy: 0.01)
        XCTAssertEqual(rox1InStart.athletePosition.y, bay1.pathIn.first!.y, accuracy: 0.01)
        XCTAssertEqual(rox1InEnd.athletePosition.x, bay1.pathIn.last!.x, accuracy: 0.01)
        XCTAssertEqual(rox1InEnd.athletePosition.y, bay1.pathIn.last!.y, accuracy: 0.01)

        let rox1OutSpan = seoulPlan.spans[3]
        let rox1OutEnd = seoulPlan.snapshot(at: rox1OutSpan.endTime - 0.0001)
        XCTAssertEqual(rox1OutEnd.athletePosition.x, bay1.pathOut.last!.x, accuracy: 0.01)
        XCTAssertEqual(rox1OutEnd.athletePosition.y, bay1.pathOut.last!.y, accuracy: 0.01)

        // Verify Station 8 final 15% sprints along pathOut to finishArchPoint and highlights .finishArch
        let station8Span = try XCTUnwrap(seoulPlan.spans.last)
        XCTAssertEqual(station8Span.stationKind, .wallBalls)
        let station8FinishSprint = seoulPlan.snapshot(at: station8Span.startTime + station8Span.duration * 0.90)
        XCTAssertEqual(station8FinishSprint.highlightedArch, .finishArch)
        let station8End = seoulPlan.snapshot(at: station8Span.endTime - 0.0001)
        XCTAssertEqual(station8End.athletePosition.x, seoul.finishArchPoint.x, accuracy: 0.01)
        XCTAssertEqual(station8End.athletePosition.y, seoul.finishArchPoint.y, accuracy: 0.01)
    }

    func testCustomTotalGoalSecondsProportionallyScalesSpans() {
        let template = HyroxPresets.menOpenSingle
        let customTotal: TimeInterval = 4500 // 1h 15m
        let plan = VenueSimulationPlan.make(
            venue: VenueCatalog.defaultVenue,
            template: template,
            customTotalGoalSeconds: customTotal
        )

        XCTAssertEqual(plan.totalDuration, customTotal, accuracy: 0.001)
        let unscaled = VenueSimulationPlan.make(venue: VenueCatalog.defaultVenue, template: template)
        let expectedRatio = customTotal / unscaled.totalDuration
        XCTAssertEqual(plan.spans[0].duration / unscaled.spans[0].duration, expectedRatio, accuracy: 0.001)
        XCTAssertEqual(plan.spans[2].duration / unscaled.spans[2].duration, expectedRatio, accuracy: 0.001)
    }

    // MARK: - Replay Plan

    func testMakeReplayFromCompletedWorkout() {
        let template = HyroxPresets.menOpenSingle
        let start = Date(timeIntervalSinceReferenceDate: 1000)
        var cursor = start
        var records: [SegmentRecord] = []

        for (index, segment) in template.segments.enumerated() {
            // Include a zero-duration edge case on index 1 to ensure 1s minimum floor works
            let duration: TimeInterval
            switch segment.type {
            case .run: duration = 270
            case .roxZone: duration = index == 1 ? 0 : 25
            case .station: duration = 210
            }
            let end = cursor.addingTimeInterval(duration)
            records.append(SegmentRecord(
                segmentId: segment.id,
                index: index,
                type: segment.type,
                startedAt: cursor,
                endedAt: end,
                pausedDuration: 0,
                measurements: SegmentMeasurements(),
                stationDisplayName: segment.stationKind?.displayName,
                plannedDistanceMeters: segment.distanceMeters,
                goalDurationSeconds: segment.goalDurationSeconds
            ))
            cursor = end
        }

        let workout = CompletedWorkout(
            templateName: "Seoul Race Replay",
            division: .menOpenSingle,
            startedAt: start,
            finishedAt: cursor,
            segments: records
        )

        let venue = VenueCatalog.match(eventText: "HYROX Seoul")
        let replay = VenueSimulationPlan.makeReplay(venue: venue, workout: workout)

        XCTAssertTrue(replay.isReplay)
        XCTAssertEqual(replay.title, "Seoul Race Replay")
        XCTAssertEqual(replay.division, .menOpenSingle)
        XCTAssertEqual(replay.spans.count, 31)
        XCTAssertGreaterThanOrEqual(replay.spans[1].duration, 1.0)

        let expectedTotal = TimeInterval(8 * 270 + 8 * 210 + 14 * 25 + 1)
        XCTAssertEqual(replay.totalDuration, expectedTotal, accuracy: 0.001)

        // Check mid-workout station snapshot
        let station1MidTime = replay.spans[2].startTime + replay.spans[2].duration * 0.5
        let station1Snap = replay.snapshot(at: station1MidTime)
        XCTAssertEqual(station1Snap.activeSpan.stationKind, .skiErg)
        XCTAssertEqual(station1Snap.completedRunCount, 1)
        XCTAssertEqual(station1Snap.completedStationNumbers.count, 0)
        assertInUnitBounds(station1Snap.athletePosition, context: "replay-station1")

        // Check end of replay
        let finishedSnap = replay.snapshot(at: replay.totalDuration + 10)
        XCTAssertTrue(finishedSnap.isFinished)
        XCTAssertEqual(finishedSnap.completedStationNumbers.count, 8)
        XCTAssertEqual(finishedSnap.completedRunCount, 8)
        XCTAssertEqual(finishedSnap.highlightedArch, .finishArch)
    }

    // MARK: - Helpers

    private func assertInUnitBounds(
        _ point: VenuePoint,
        context: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertGreaterThanOrEqual(point.x, 0.0, "\(context) x < 0", file: file, line: line)
        XCTAssertLessThanOrEqual(point.x, 1.0, "\(context) x > 1", file: file, line: line)
        XCTAssertGreaterThanOrEqual(point.y, 0.0, "\(context) y < 0", file: file, line: line)
        XCTAssertLessThanOrEqual(point.y, 1.0, "\(context) y > 1", file: file, line: line)
    }

    private func assertRectInUnitBounds(
        _ rect: VenueRect,
        context: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertGreaterThan(rect.width, 0.0, "\(context) width <= 0", file: file, line: line)
        XCTAssertGreaterThan(rect.height, 0.0, "\(context) height <= 0", file: file, line: line)
        XCTAssertGreaterThanOrEqual(rect.minX, 0.0, "\(context) minX < 0", file: file, line: line)
        XCTAssertLessThanOrEqual(rect.maxX, 1.0, "\(context) maxX > 1", file: file, line: line)
        XCTAssertGreaterThanOrEqual(rect.minY, 0.0, "\(context) minY < 0", file: file, line: line)
        XCTAssertLessThanOrEqual(rect.maxY, 1.0, "\(context) maxY > 1", file: file, line: line)
    }

    private func rectCorners(_ rect: VenueRect) -> [VenuePoint] {
        [
            VenuePoint(x: rect.minX, y: rect.minY),
            VenuePoint(x: rect.maxX, y: rect.minY),
            VenuePoint(x: rect.maxX, y: rect.maxY),
            VenuePoint(x: rect.minX, y: rect.maxY)
        ]
    }

    private func rectsOverlap(_ a: VenueRect, _ b: VenueRect) -> Bool {
        let eps = 1e-6
        return a.minX + eps < b.maxX
            && a.maxX - eps > b.minX
            && a.minY + eps < b.maxY
            && a.maxY - eps > b.minY
    }

    private func polygonContains(_ polygon: [VenuePoint], point: VenuePoint) -> Bool {
        guard polygon.count >= 3 else { return false }
        var inside = false
        var j = polygon.count - 1
        for i in 0..<polygon.count {
            let pi = polygon[i]
            let pj = polygon[j]
            let intersects = ((pi.y > point.y) != (pj.y > point.y))
                && (point.x < (pj.x - pi.x) * (point.y - pi.y) / ((pj.y - pi.y) == 0 ? 1e-9 : (pj.y - pi.y)) + pi.x)
            if intersects {
                inside.toggle()
            }
            j = i
        }
        return inside
    }
}
