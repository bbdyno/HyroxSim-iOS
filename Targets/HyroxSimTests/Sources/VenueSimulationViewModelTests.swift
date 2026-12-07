//
//  VenueSimulationViewModelTests.swift
//  HyroxSimTests
//
//  Created by bbdyno on 12/7/26.
//

import XCTest
import HyroxCore
@testable import HyroxSim

@MainActor
final class VenueSimulationViewModelTests: XCTestCase {

    func testInitialVenueMatchesRaceTarget() {
        let target = RaceTarget(
            eventName: "HYROX Seoul",
            city: "Seoul",
            date: Date(),
            division: .womenProSingle,
            goalDurationSeconds: 5_400
        )

        let vm = VenueSimulationViewModel(
            initialTemplate: HyroxPresets.womenProSingle,
            raceTarget: target
        )

        XCTAssertEqual(vm.selectedVenue.id, "seoul-kintex")
        XCTAssertTrue(vm.selectedVenue.isOfficialMap)
        XCTAssertEqual(vm.mode, .goal)
        XCTAssertEqual(vm.selectedDivision, .womenProSingle)
        XCTAssertEqual(vm.plan.totalDuration, 5_400, accuracy: 0.01)
        XCTAssertFalse(vm.canSwitchMode)
        XCTAssertFalse(vm.isPlaying)
    }

    func testSeoulKintexMatchedForKoreanKeywords() {
        let seoulTarget = RaceTarget(
            eventName: "HYROX 서울",
            city: "서울",
            date: Date()
        )
        let seoulVM = VenueSimulationViewModel(
            initialTemplate: HyroxPresets.menOpenSingle,
            raceTarget: seoulTarget
        )
        XCTAssertEqual(seoulVM.selectedVenue.id, "seoul-kintex")
        XCTAssertTrue(seoulVM.selectedVenue.isOfficialMap)

        let kintexTarget = RaceTarget(
            eventName: "HYROX 킨텍스",
            city: "고양",
            date: Date()
        )
        let kintexVM = VenueSimulationViewModel(
            initialTemplate: HyroxPresets.menOpenSingle,
            raceTarget: kintexTarget
        )
        XCTAssertEqual(kintexVM.selectedVenue.id, "seoul-kintex")
        XCTAssertTrue(kintexVM.selectedVenue.isOfficialMap)

        XCTAssertEqual(VenueCatalog.match(eventText: "서울").id, "seoul-kintex")
        XCTAssertEqual(VenueCatalog.match(eventText: "킨텍스").id, "seoul-kintex")
    }

    func testSelectVenuePreservesRelativeProgress() throws {
        let vm = VenueSimulationViewModel(initialTemplate: HyroxPresets.menOpenSingle)
        XCTAssertEqual(vm.selectedVenue.id, VenueCatalog.defaultVenue.id)

        vm.scrub(toProgress: 0.45)
        XCTAssertEqual(vm.snapshot.overallProgress, 0.45, accuracy: 0.001)

        let london = try XCTUnwrap(VenueCatalog.venue(withId: "london-excel"))
        vm.selectVenue(london)

        XCTAssertEqual(vm.selectedVenue.id, "london-excel")
        XCTAssertEqual(vm.snapshot.overallProgress, 0.45, accuracy: 0.001)
        XCTAssertEqual(vm.selectedVenue.inArchPassesBeforeEntry(forRunIndex: 2), 0)
    }

    func testStepSegmentAdvancesAndRewindsCleanly() {
        let vm = VenueSimulationViewModel(initialTemplate: HyroxPresets.menOpenSingle)
        XCTAssertEqual(vm.snapshot.activeSpan.segmentIndex, 0)
        XCTAssertEqual(vm.snapshot.activeSpan.displayTitle, "RUN 1")

        vm.stepSegment(by: 1)
        XCTAssertEqual(vm.snapshot.activeSpan.segmentIndex, 1)
        XCTAssertEqual(vm.snapshot.activeSpan.type, .roxZone)

        vm.stepSegment(by: 1)
        XCTAssertEqual(vm.snapshot.activeSpan.segmentIndex, 2)
        XCTAssertEqual(vm.snapshot.activeSpan.stationNumber, 1)
        XCTAssertEqual(vm.snapshot.activeSpan.stationKind, .skiErg)

        vm.stepSegment(by: -1)
        XCTAssertEqual(vm.snapshot.activeSpan.segmentIndex, 1)

        vm.stepSegment(by: -100)
        XCTAssertEqual(vm.snapshot.activeSpan.segmentIndex, 0)
    }

    func testJumpToStationSelectsBayAndUpdatesCompletedStations() {
        let vm = VenueSimulationViewModel(initialTemplate: HyroxPresets.menOpenSingle)

        vm.jumpToStation(5)

        XCTAssertEqual(vm.snapshot.activeSpan.type, .station)
        XCTAssertEqual(vm.snapshot.activeSpan.stationNumber, 5)
        XCTAssertEqual(vm.snapshot.activeSpan.stationKind, .rowing)
        XCTAssertEqual(vm.selectedStationNumber, 5)
        XCTAssertEqual(vm.snapshot.completedStationNumbers, Set([1, 2, 3, 4]))
    }

    func testAdvanceTickSpeedAndCompletion() {
        let vm = VenueSimulationViewModel(initialTemplate: HyroxPresets.menOpenSingle)
        vm.speedMultiplier = 30

        vm.advanceTick(dt: 1.0)
        XCTAssertEqual(vm.elapsedSeconds, 0, accuracy: 0.0001, "Should not advance while paused")

        vm.togglePlay()
        XCTAssertTrue(vm.isPlaying)

        vm.advanceTick(dt: 1.0)
        XCTAssertEqual(vm.elapsedSeconds, 30.0, accuracy: 0.001)

        vm.advanceTick(dt: vm.plan.totalDuration)
        XCTAssertEqual(vm.elapsedSeconds, vm.plan.totalDuration, accuracy: 0.001)
        XCTAssertTrue(vm.snapshot.isFinished)
        XCTAssertFalse(vm.isPlaying)

        vm.restart()
        XCTAssertEqual(vm.elapsedSeconds, 0, accuracy: 0.0001)
        XCTAssertFalse(vm.isPlaying)
        XCTAssertFalse(vm.snapshot.isFinished)
    }

    func testReplayModeBuildsFromCompletedWorkoutAndSwitchesToGoal() {
        let template = HyroxPresets.menOpenSingle
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        var cursor = start
        var records: [SegmentRecord] = []

        for (index, segment) in template.segments.enumerated() {
            let duration: TimeInterval
            switch segment.type {
            case .run: duration = 260
            case .roxZone: duration = 20
            case .station: duration = 180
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
            templateName: "Tokyo Replay",
            division: .menOpenSingle,
            startedAt: start,
            finishedAt: cursor,
            segments: records
        )
        let target = RaceTarget(eventName: "HYROX Tokyo", city: "Tokyo", date: Date())

        let vm = VenueSimulationViewModel(
            initialTemplate: template,
            raceTarget: target,
            replayWorkout: workout
        )

        XCTAssertTrue(["tokyo-bigsight", "yokohama-pacifico"].contains(vm.selectedVenue.id))
        XCTAssertEqual(vm.mode, .replay)
        XCTAssertTrue(vm.canSwitchMode)
        XCTAssertTrue(vm.plan.isReplay)
        XCTAssertEqual(vm.plan.totalDuration, TimeInterval(8 * 260 + 8 * 180 + 15 * 20), accuracy: 0.01)

        vm.scrub(toProgress: 0.5)
        vm.selectMode(.goal)
        XCTAssertEqual(vm.mode, .goal)
        XCTAssertFalse(vm.plan.isReplay)
        XCTAssertEqual(vm.snapshot.overallProgress, 0.5, accuracy: 0.001)
    }

    func testCycleSpeedAndUpdateContext() {
        let vm = VenueSimulationViewModel(initialTemplate: HyroxPresets.menOpenSingle)
        XCTAssertEqual(vm.speedMultiplier, 30)

        vm.cycleSpeed()
        XCTAssertEqual(vm.speedMultiplier, 60)
        vm.cycleSpeed()
        XCTAssertEqual(vm.speedMultiplier, 1)

        vm.togglePlay()
        XCTAssertTrue(vm.isPlaying)

        let tokyoTarget = RaceTarget(eventName: "HYROX Tokyo", city: "Tokyo", date: Date())
        vm.updateContext(template: HyroxPresets.mixedDouble, raceTarget: tokyoTarget)

        XCTAssertFalse(vm.isPlaying)
        XCTAssertEqual(vm.elapsedSeconds, 0, accuracy: 0.0001)
        XCTAssertTrue(["tokyo-bigsight", "yokohama-pacifico"].contains(vm.selectedVenue.id))
        XCTAssertEqual(vm.selectedDivision, .mixedDouble)
    }

    func testGlobalVenuesAndRegionFiltering() {
        let vm = VenueSimulationViewModel(initialTemplate: HyroxPresets.menOpenSingle)

        XCTAssertGreaterThanOrEqual(vm.venues.count, 70)
        XCTAssertEqual(vm.venues.count, VenueCatalog.all.count)
        XCTAssertNil(vm.selectedRegion)
        XCTAssertEqual(vm.filteredVenues.count, VenueCatalog.all.count)

        for region in VenueRegion.allCases {
            vm.selectRegion(region)
            XCTAssertEqual(vm.selectedRegion, region)
            let expectedCount = VenueCatalog.all.filter { $0.region == region }.count
            XCTAssertGreaterThan(expectedCount, 0)
            XCTAssertEqual(vm.filteredVenues.count, expectedCount)
            XCTAssertTrue(vm.filteredVenues.allSatisfy { $0.region == region })
            XCTAssertEqual(vm.selectedVenue.region, region)
        }

        vm.selectRegion(nil)
        XCTAssertNil(vm.selectedRegion)
        XCTAssertEqual(vm.filteredVenues.count, VenueCatalog.all.count)
    }

    func testToggleOfficialMapsOnlyFiltersToOfficialVenues() {
        let vm = VenueSimulationViewModel(initialTemplate: HyroxPresets.menOpenSingle)

        XCTAssertFalse(vm.onlyOfficialMaps)
        XCTAssertGreaterThanOrEqual(vm.officialVenueCount, 20)
        XCTAssertEqual(vm.filteredVenues.count, VenueCatalog.all.count)

        vm.toggleOfficialMapsOnly()

        XCTAssertTrue(vm.onlyOfficialMaps)
        XCTAssertGreaterThanOrEqual(vm.filteredVenues.count, 20)
        XCTAssertEqual(vm.filteredVenues.count, VenueCatalog.officialVenues.count)
        XCTAssertTrue(vm.filteredVenues.allSatisfy(\.isOfficialMap))
        XCTAssertTrue(vm.selectedVenue.isOfficialMap)

        vm.toggleOfficialMapsOnly()

        XCTAssertFalse(vm.onlyOfficialMaps)
        XCTAssertEqual(vm.filteredVenues.count, vm.venues.count)
    }

    func testGlobalSearchFindsWorldwideVenues() throws {
        let suiteName = "VenueSimulationViewModelTests.search.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = VenueCustomOverrideStore(defaults: defaults, storageKey: "test.overrides")
        let vm = VenueSimulationViewModel(
            initialTemplate: HyroxPresets.menOpenSingle,
            overrideStore: store
        )

        for keyword in ["서울", "킨텍스"] {
            vm.updateSearchQuery(keyword)
            XCTAssertFalse(vm.filteredVenues.isEmpty, "Expected results for \(keyword)")
            XCTAssertTrue(
                vm.filteredVenues.contains { $0.id == "seoul-kintex" && $0.isOfficialMap },
                "Expected seoul-kintex official map for \(keyword)"
            )
        }

        for city in ["Hamburg", "Cardiff", "Dubai"] {
            vm.updateSearchQuery(city)
            XCTAssertFalse(vm.filteredVenues.isEmpty, "Expected search results for \(city)")
            XCTAssertTrue(vm.filteredVenues.contains {
                $0.defaultName.localizedCaseInsensitiveContains(city)
                    || $0.venueHallName.localizedCaseInsensitiveContains(city)
                    || $0.cityKeywords.contains(where: { $0.localizedCaseInsensitiveContains(city) })
            }, "Expected matching venue for \(city)")
        }

        vm.updateSearchQuery("zzzz-no-such-venue")
        XCTAssertTrue(vm.filteredVenues.isEmpty)

        vm.updateSearchQuery("")
        XCTAssertEqual(vm.filteredVenues.count, vm.venues.count)
    }

    func testApplyAndResetCustomOverride() throws {
        let suiteName = "VenueSimulationViewModelTests.override.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = VenueCustomOverrideStore(defaults: defaults, storageKey: "test.overrides")
        let vm = VenueSimulationViewModel(
            initialTemplate: HyroxPresets.menOpenSingle,
            overrideStore: store
        )

        XCTAssertFalse(vm.hasCustomOverrideForSelectedVenue)
        vm.scrub(toProgress: 0.4)

        let originalTopology = vm.selectedVenue.topology
        let originalTrackLength = vm.selectedVenue.trackLengthMeters
        let originalRun1Distance = vm.selectedVenue.runDistanceMeters(forRunIndex: 1)
        let originalRun1Arch = vm.selectedVenue.inArchSighting(forRunIndex: 1)
        let originalRun8Arch = vm.selectedVenue.inArchSighting(forRunIndex: 8)

        let targetTopology: VenueTopology = originalTopology == .ovalStadium ? .cruciformNave : .ovalStadium
        var draft = vm.makeCurrentOverrideDraft()
        draft.topology = targetTopology
        draft.trackLengthMeters = 520
        draft.run1Meters = 1050
        draft.run2To7Meters = 980
        draft.run8Meters = 1030
        draft.run1ArchSighting = 3
        draft.run2To7ArchSighting = 2
        draft.run8ArchSighting = 4

        vm.applyCustomOverride(draft)

        XCTAssertTrue(vm.hasCustomOverrideForSelectedVenue)
        XCTAssertEqual(vm.selectedVenue.topology, targetTopology)
        XCTAssertEqual(vm.selectedVenue.trackLengthMeters, 520)
        XCTAssertEqual(vm.selectedVenue.runDistanceMeters(forRunIndex: 1), 1050)
        XCTAssertEqual(vm.selectedVenue.runDistanceMeters(forRunIndex: 4), 980)
        XCTAssertEqual(vm.selectedVenue.runDistanceMeters(forRunIndex: 8), 1030)
        XCTAssertEqual(vm.selectedVenue.inArchSighting(forRunIndex: 1), 3)
        XCTAssertEqual(vm.selectedVenue.inArchSighting(forRunIndex: 4), 2)
        XCTAssertEqual(vm.selectedVenue.inArchSighting(forRunIndex: 8), 4)
        XCTAssertEqual(vm.snapshot.overallProgress, 0.4, accuracy: 0.001)

        vm.resetCustomOverride()

        XCTAssertFalse(vm.hasCustomOverrideForSelectedVenue)
        XCTAssertEqual(vm.selectedVenue.topology, originalTopology)
        XCTAssertEqual(vm.selectedVenue.trackLengthMeters, originalTrackLength)
        XCTAssertEqual(vm.selectedVenue.runDistanceMeters(forRunIndex: 1), originalRun1Distance)
        XCTAssertEqual(vm.selectedVenue.inArchSighting(forRunIndex: 1), originalRun1Arch)
        XCTAssertEqual(vm.selectedVenue.inArchSighting(forRunIndex: 8), originalRun8Arch)
        XCTAssertEqual(vm.snapshot.overallProgress, 0.4, accuracy: 0.001)
    }

    func testCountryFlagHelper() {
        XCTAssertEqual(VenueSimulationViewModel.countryFlag(for: "KR"), "🇰🇷")
        XCTAssertEqual(VenueSimulationViewModel.countryFlag(for: "de"), "🇩🇪")
        XCTAssertEqual(VenueSimulationViewModel.countryFlag(for: "US"), "🇺🇸")
        XCTAssertEqual(VenueSimulationViewModel.countryFlag(for: "GB"), "🇬🇧")
        XCTAssertEqual(VenueSimulationViewModel.countryFlag(for: ""), "")
        XCTAssertEqual(VenueSimulationViewModel.countryFlag(for: "A"), "")
        XCTAssertEqual(VenueSimulationViewModel.countryFlag(for: "USA"), "")
        XCTAssertEqual(VenueSimulationViewModel.countryFlag(for: "12"), "")
        XCTAssertEqual(VenueSimulationViewModel.countryFlag(for: "한국"), "")
    }

    func testToggle3DMode() {
        let vm = VenueSimulationViewModel(initialTemplate: HyroxPresets.menOpenSingle)
        XCTAssertFalse(vm.is3DMode)

        vm.toggle3DMode()
        XCTAssertTrue(vm.is3DMode)

        vm.toggle3DMode()
        XCTAssertFalse(vm.is3DMode)
    }

    func testJumpToRunAndRunSplitRows() {
        let vm = VenueSimulationViewModel(initialTemplate: HyroxPresets.menOpenSingle)

        XCTAssertEqual(vm.runSplitRows.count, 8)
        XCTAssertEqual(vm.runSplitRows.reduce(0) { $0 + $1.distanceMeters }, 8_000)

        vm.jumpToRun(1)
        XCTAssertEqual(vm.snapshot.activeSpan.type, .run)
        XCTAssertEqual(vm.activeRunIndex, 1)
        let r1Distance = vm.selectedVenue.runDistanceMeters(forRunIndex: 1)
        XCTAssertEqual(vm.segmentReadoutText, "RUN 1/8 · \(r1Distance)M")

        vm.jumpToRun(8)
        XCTAssertEqual(vm.snapshot.activeSpan.type, .run)
        XCTAssertEqual(vm.activeRunIndex, 8)
        let r8Distance = vm.selectedVenue.runDistanceMeters(forRunIndex: 8)
        XCTAssertEqual(vm.runSplitRows[7].distanceMeters, r8Distance)
        XCTAssertTrue(vm.runSplitRows[7].usesWallBallArch)
        XCTAssertEqual(vm.segmentReadoutText, "RUN 8/8 · \(r8Distance)M")
        XCTAssertTrue(vm.gateRoxReadoutText.hasSuffix("WB IN"))
    }
}
