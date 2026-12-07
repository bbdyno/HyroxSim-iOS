//
//  VenueSimulationViewModel.swift
//  HyroxSim
//
//  Created by bbdyno on 12/7/26.
//

import Foundation
import Observation
import HyroxCore

@Observable
@MainActor
final class VenueSimulationViewModel {

    enum SimulationMode: String, CaseIterable, Equatable, Hashable, Sendable {
        case goal
        case replay
    }

    static let speedOptions: [Double] = [1, 10, 30, 60]

    private let overrideStore: VenueCustomOverrideStore

    var venues: [HyroxVenue] {
        _ = overrideRevision
        return VenueCatalog.all.map { overrideStore.resolvedVenue($0) }
    }

    private(set) var selectedVenue: HyroxVenue
    private(set) var selectedRegion: VenueRegion? = nil
    var onlyOfficialMaps: Bool = false
    var searchQuery: String = ""
    var isShowingOverrideSheet: Bool = false
    private(set) var mode: SimulationMode
    private(set) var selectedDivision: HyroxDivision
    private(set) var elapsedSeconds: TimeInterval = 0
    var isPlaying: Bool = false
    var is3DMode: Bool = false
    var speedMultiplier: Double = 30
    var selectedStationNumber: Int?

    var filteredVenues: [HyroxVenue] {
        _ = overrideRevision
        return VenueCatalog.search(searchQuery, in: selectedRegion)
            .filter { !onlyOfficialMaps || $0.isOfficialMap }
            .map { overrideStore.resolvedVenue($0) }
    }

    var officialVenueCount: Int {
        VenueCatalog.officialVenues.count
    }

    var hasCustomOverrideForSelectedVenue: Bool {
        _ = overrideRevision
        return overrideStore.hasOverride(for: selectedVenue.id)
    }

    private(set) var plan: VenueSimulationPlan
    private(set) var snapshot: VenueSimulationSnapshot

    private var baseTemplate: WorkoutTemplate
    private var raceTarget: RaceTarget?
    private var replayWorkout: CompletedWorkout?
    private var usesDivisionOverride: Bool = false
    private var overrideRevision: Int = 0

    init(
        initialTemplate: WorkoutTemplate,
        raceTarget: RaceTarget? = nil,
        replayWorkout: CompletedWorkout? = nil,
        overrideStore: VenueCustomOverrideStore = .shared
    ) {
        self.overrideStore = overrideStore
        let matchedVenue = overrideStore.resolvedVenue(VenueCatalog.match(for: raceTarget))
        let initialMode: SimulationMode = replayWorkout != nil ? .replay : .goal
        let initialDivision = replayWorkout?.division
            ?? initialTemplate.division
            ?? raceTarget?.division
            ?? .menOpenSingle

        let builtPlan = Self.buildPlan(
            venue: matchedVenue,
            mode: initialMode,
            baseTemplate: initialTemplate,
            raceTarget: raceTarget,
            replayWorkout: replayWorkout,
            selectedDivision: initialDivision,
            usesDivisionOverride: false
        )

        self.baseTemplate = initialTemplate
        self.raceTarget = raceTarget
        self.replayWorkout = replayWorkout
        self.selectedVenue = matchedVenue
        self.mode = initialMode
        self.selectedDivision = initialDivision
        self.plan = builtPlan
        self.snapshot = builtPlan.snapshot(at: 0)

        #if DEBUG
        let debugArgs = ProcessInfo.processInfo.arguments
        if debugArgs.contains("-Venue3D") {
            self.is3DMode = true
        }
        if let idx = debugArgs.firstIndex(of: "-VenueProgress"),
           debugArgs.indices.contains(idx + 1),
           let ratio = Double(debugArgs[idx + 1]) {
            self.scrub(toProgress: ratio)
        }
        #endif
    }

    // MARK: - Capabilities

    var canSwitchMode: Bool {
        replayWorkout != nil
    }

    var canSwitchDivision: Bool {
        mode == .goal
    }

    // MARK: - Actions

    func updateContext(
        template: WorkoutTemplate,
        raceTarget: RaceTarget?,
        replayWorkout: CompletedWorkout? = nil
    ) {
        self.isPlaying = false
        self.elapsedSeconds = 0
        self.selectedStationNumber = nil
        self.baseTemplate = template
        self.raceTarget = raceTarget
        self.replayWorkout = replayWorkout
        self.usesDivisionOverride = false
        self.selectedVenue = overrideStore.resolvedVenue(VenueCatalog.match(for: raceTarget))
        if let region = selectedRegion, selectedVenue.region != region {
            self.selectedRegion = nil
        }
        self.mode = replayWorkout != nil ? .replay : .goal
        self.selectedDivision = replayWorkout?.division
            ?? template.division
            ?? raceTarget?.division
            ?? .menOpenSingle
        rebuildPlan(preservingProgressRatio: 0)
    }

    func updateSearchQuery(_ query: String) {
        searchQuery = query
    }

    func selectRegion(_ region: VenueRegion?) {
        selectedRegion = region
        if let region, selectedVenue.region != region, let firstInRegion = filteredVenues.first {
            selectVenue(firstInRegion)
        }
    }

    func toggleOfficialMapsOnly() {
        onlyOfficialMaps.toggle()
        if onlyOfficialMaps, !selectedVenue.isOfficialMap, let firstOfficial = filteredVenues.first {
            selectVenue(firstOfficial)
        }
    }

    func toggle3DMode() {
        is3DMode.toggle()
    }

    func selectVenue(_ venue: HyroxVenue) {
        let resolved = overrideStore.resolvedVenue(venue)
        guard resolved != selectedVenue else { return }
        let ratio = snapshot.overallProgress
        selectedVenue = resolved
        rebuildPlan(preservingProgressRatio: ratio)
    }

    // MARK: - Athlete Guide Custom Override

    func hasCustomOverride(for venueId: String) -> Bool {
        _ = overrideRevision
        return overrideStore.hasOverride(for: venueId)
    }

    func makeCurrentOverrideDraft() -> VenueCustomOverride {
        overrideStore.override(for: selectedVenue.id) ?? VenueCustomOverride(from: selectedVenue)
    }

    func applyCustomOverride(_ override: VenueCustomOverride) {
        overrideStore.save(override)
        overrideRevision &+= 1
        let rawBaseVenue = VenueCatalog.venue(withId: override.venueId)
            ?? VenueCatalog.venue(withId: selectedVenue.id)
            ?? selectedVenue
        let ratio = snapshot.overallProgress
        selectedVenue = overrideStore.resolvedVenue(rawBaseVenue)
        rebuildPlan(preservingProgressRatio: ratio)
    }

    func resetCustomOverride() {
        overrideStore.removeOverride(for: selectedVenue.id)
        overrideRevision &+= 1
        let ratio = snapshot.overallProgress
        if let original = VenueCatalog.venue(withId: selectedVenue.id) {
            selectedVenue = original
        }
        rebuildPlan(preservingProgressRatio: ratio)
    }

    func countryFlag(for countryCode: String) -> String {
        Self.countryFlag(for: countryCode)
    }

    static func countryFlag(for countryCode: String) -> String {
        let normalized = countryCode
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        let scalars = Array(normalized.unicodeScalars)
        guard scalars.count == 2 else { return "" }

        var flagScalars = String.UnicodeScalarView()
        for scalar in scalars {
            guard scalar.isASCII,
                  scalar.value >= 0x41,
                  scalar.value <= 0x5A,
                  let regional = UnicodeScalar(0x1F1E6 + (scalar.value - 0x41)) else {
                return ""
            }
            flagScalars.append(regional)
        }
        return String(flagScalars)
    }

    func selectMode(_ newMode: SimulationMode) {
        guard newMode != mode else { return }
        if newMode == .replay && replayWorkout == nil { return }
        let ratio = snapshot.overallProgress
        mode = newMode
        rebuildPlan(preservingProgressRatio: ratio)
    }

    func selectDivision(_ division: HyroxDivision) {
        guard division != selectedDivision else { return }
        selectedDivision = division
        usesDivisionOverride = (division != baseTemplate.division)
        guard mode == .goal else { return }
        let ratio = snapshot.overallProgress
        rebuildPlan(preservingProgressRatio: ratio)
    }

    func togglePlay() {
        if isPlaying {
            pause()
            return
        }
        if snapshot.isFinished || (plan.totalDuration > 0 && elapsedSeconds >= plan.totalDuration) {
            elapsedSeconds = 0
            selectedStationNumber = nil
            recomputeSnapshot()
        }
        isPlaying = true
    }

    func pause() {
        isPlaying = false
    }

    func restart() {
        isPlaying = false
        elapsedSeconds = 0
        selectedStationNumber = nil
        recomputeSnapshot()
    }

    func cycleSpeed() {
        if let idx = Self.speedOptions.firstIndex(of: speedMultiplier) {
            let nextIndex = (idx + 1) % Self.speedOptions.count
            speedMultiplier = Self.speedOptions[nextIndex]
        } else {
            speedMultiplier = Self.speedOptions[0]
        }
    }

    func scrub(toProgress progress: Double) {
        let clamped = min(max(progress, 0), 1)
        elapsedSeconds = clamped * plan.totalDuration
        recomputeSnapshot()
        selectedStationNumber = snapshot.activeSpan.stationNumber
    }

    var scrubProgress: Double {
        get { snapshot.overallProgress }
        set { scrub(toProgress: newValue) }
    }

    func stepSegment(by delta: Int) {
        guard !plan.spans.isEmpty else { return }
        let currentIndex = snapshot.activeSpan.segmentIndex
        let targetIndex = min(max(currentIndex + delta, 0), plan.spans.count - 1)
        let targetSpan = plan.spans[targetIndex]
        elapsedSeconds = targetSpan.startTime
        recomputeSnapshot()
        selectedStationNumber = snapshot.activeSpan.stationNumber
    }

    func jumpToStation(_ stationNumber: Int) {
        guard let span = plan.spans.first(where: {
            $0.type == .station && $0.stationNumber == stationNumber
        }) ?? plan.spans.first(where: { $0.stationNumber == stationNumber }) else {
            return
        }
        elapsedSeconds = span.startTime
        selectedStationNumber = stationNumber
        recomputeSnapshot()
    }

    func jumpToRun(_ runIndex: Int) {
        guard let span = plan.spans.first(where: {
            $0.type == .run && $0.runIndex == runIndex
        }) else {
            return
        }
        let epsilon = min(0.05, max(span.duration * 0.5, 0))
        elapsedSeconds = span.startTime + epsilon
        selectedStationNumber = nil
        recomputeSnapshot()
    }

    func advanceTick(dt: TimeInterval) {
        guard isPlaying, dt > 0, plan.totalDuration > 0 else { return }
        let next = elapsedSeconds + dt * speedMultiplier
        if next >= plan.totalDuration {
            elapsedSeconds = plan.totalDuration
            isPlaying = false
        } else {
            elapsedSeconds = next
        }
        recomputeSnapshot()
        selectedStationNumber = snapshot.activeSpan.stationNumber
    }

    // MARK: - Formatted Tactical Readouts

    var elapsedClockText: String {
        DurationFormatter.hms(snapshot.elapsedSeconds)
    }

    var totalClockText: String {
        DurationFormatter.hms(snapshot.totalSeconds)
    }

    var clockText: String {
        "\(elapsedClockText) / \(totalClockText)"
    }

    var speedText: String {
        "\(Int(speedMultiplier))×"
    }

    var currentSegmentAccentType: SegmentType {
        snapshot.activeSpan.type
    }

    var totalRunCount: Int {
        max(plan.spans.filter { $0.type == .run }.count, 1)
    }

    var runSplitRows: [VenueRunSplitRow] {
        plan.runSplitRows
    }

    var activeRunIndex: Int? {
        snapshot.isFinished ? nil : snapshot.activeSpan.runIndex
    }

    var hallScaleText: String {
        "\(selectedVenue.hallWidthMeters)m × \(selectedVenue.hallDepthMeters)m · \(selectedVenue.venueHallName)"
    }

    var segmentReadoutText: String {
        if snapshot.isFinished {
            return "FINISH"
        }
        switch snapshot.activeSpan.type {
        case .run:
            let runIdx = snapshot.activeSpan.runIndex ?? 1
            let distance = selectedVenue.runDistanceMeters(forRunIndex: runIdx)
            return "RUN \(runIdx)/\(totalRunCount) · \(distance)M"
        case .roxZone, .station:
            return snapshot.activeSpan.displayTitle
        }
    }

    var lapReadoutText: String {
        if !snapshot.isFinished,
           let currentLap = snapshot.currentRunLap,
           let totalLaps = snapshot.totalRunLaps {
            return "LAP \(currentLap) / \(Self.formattedLapCount(totalLaps))"
        }
        return "\(selectedVenue.trackLengthMeters)M"
    }

    var perLapTargetText: String {
        if let perLap = snapshot.perLapTargetSeconds {
            return "\(DurationFormatter.ms(perLap)) /LAP"
        }
        if snapshot.activeSpan.type == .station {
            let target = snapshot.activeSpan.goalDuration ?? snapshot.activeSpan.duration
            return DurationFormatter.ms(target)
        }
        if snapshot.activeSpan.type == .roxZone {
            return DurationFormatter.ms(snapshot.activeSpan.duration)
        }
        return "—"
    }

    var gateRoxReadoutText: String {
        if snapshot.isFinished {
            return "FINISH ARCH"
        }
        if snapshot.activeSpan.type == .run {
            let runIdx = snapshot.activeSpan.runIndex ?? 1
            let sighting = selectedVenue.inArchSighting(forRunIndex: runIdx)
            let ordinal = Self.ordinalString(for: sighting)
            if selectedVenue.usesWallBallArch(forRunIndex: runIdx) {
                return "\(ordinal) WB IN"
            }
            return "\(ordinal) IN ARCH"
        }
        if snapshot.activeSpan.type == .roxZone {
            return "\(selectedVenue.roxZoneTransitMeters)M"
        }
        let stationNum = snapshot.activeSpan.stationNumber ?? 0
        return stationNum > 0 ? "BAY \(stationNum)/8" : "\(selectedVenue.roxZoneTransitMeters)M"
    }

    var strategyHeadline: String {
        "\(selectedVenue.defaultName.uppercased()) · \(selectedVenue.hallWidthMeters)×\(selectedVenue.hallDepthMeters)M (\(selectedVenue.trackLengthMeters)M LOOP)"
    }

    var strategyDetail: String {
        if snapshot.isFinished {
            return HyroxSimStrings.Localizable.Venue.Finished.status
        }
        switch snapshot.activeSpan.type {
        case .run:
            let runIdx = snapshot.activeSpan.runIndex ?? 1
            let distanceMeters = selectedVenue.runDistanceMeters(forRunIndex: runIdx)
            let distanceText = Self.formattedMeters(distanceMeters)
            let sighting = selectedVenue.inArchSighting(forRunIndex: runIdx)
            let usesWBArch = selectedVenue.usesWallBallArch(forRunIndex: runIdx)
            let perLap = snapshot.perLapTargetSeconds
                ?? selectedVenue.targetLapDuration(
                    forRunDuration: snapshot.activeSpan.duration,
                    runIndex: runIdx
                )
            let perLapText = DurationFormatter.ms(perLap)

            if Locale.current.language.languageCode?.identifier == "ko" {
                let archRule = usesWBArch
                    ? "Run 8 전용 WB IN 아치 \(sighting)회차 진입"
                    : "IN 아치 \(sighting)회차 진입"
                return "Run \(runIdx) \(distanceText)m · \(archRule) · 1랩 목표 \(perLapText)"
            } else {
                let archRule = usesWBArch
                    ? "Run 8 WB IN Arch #\(sighting)"
                    : "Enter IN Arch #\(sighting)"
                return "Run \(runIdx) · \(distanceText)m · \(archRule) · \(perLapText)/lap"
            }

        case .roxZone:
            let stationName = snapshot.activeSpan.relatedStationKind?.displayName ?? "Station"
            let meters = selectedVenue.roxZoneTransitMeters
            if snapshot.activeSpan.isEnteringStation {
                return HyroxSimStrings.Localizable.Venue.Roxzone.enteringFormat(stationName, meters)
            } else {
                return HyroxSimStrings.Localizable.Venue.Roxzone.exitingFormat(stationName, meters)
            }

        case .station:
            let stationNumber = snapshot.activeSpan.stationNumber ?? 1
            let targetDuration = snapshot.activeSpan.goalDuration ?? snapshot.activeSpan.duration
            return HyroxSimStrings.Localizable.Venue.Station.activeFormat(
                stationNumber,
                DurationFormatter.ms(targetDuration)
            )
        }
    }

    static func formattedLapCount(_ laps: Double) -> String {
        if abs(laps - laps.rounded()) < 0.05 {
            return "\(Int(laps.rounded()))"
        }
        return String(format: "%.1f", laps)
    }

    static func formattedMeters(_ meters: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: NSNumber(value: meters)) ?? "\(meters)"
    }

    private static func ordinalString(for number: Int) -> String {
        let mod100 = number % 100
        if (11...13).contains(mod100) {
            return "\(number)TH"
        }
        switch number % 10 {
        case 1: return "\(number)ST"
        case 2: return "\(number)ND"
        case 3: return "\(number)RD"
        default: return "\(number)TH"
        }
    }

    func stationGoalDuration(for stationNumber: Int) -> TimeInterval? {
        guard let span = plan.spans.first(where: {
            $0.type == .station && $0.stationNumber == stationNumber
        }) else {
            return nil
        }
        return span.goalDuration ?? span.duration
    }

    // MARK: - Private

    private func rebuildPlan(preservingProgressRatio ratio: Double) {
        let clampedRatio = min(max(ratio, 0), 1)
        let updatedPlan = Self.buildPlan(
            venue: selectedVenue,
            mode: mode,
            baseTemplate: baseTemplate,
            raceTarget: raceTarget,
            replayWorkout: replayWorkout,
            selectedDivision: selectedDivision,
            usesDivisionOverride: usesDivisionOverride
        )
        plan = updatedPlan
        elapsedSeconds = clampedRatio * updatedPlan.totalDuration
        recomputeSnapshot()
        selectedStationNumber = snapshot.activeSpan.stationNumber
    }

    private func recomputeSnapshot() {
        snapshot = plan.snapshot(at: elapsedSeconds)
    }

    private static func buildPlan(
        venue: HyroxVenue,
        mode: SimulationMode,
        baseTemplate: WorkoutTemplate,
        raceTarget: RaceTarget?,
        replayWorkout: CompletedWorkout?,
        selectedDivision: HyroxDivision,
        usesDivisionOverride: Bool
    ) -> VenueSimulationPlan {
        if mode == .replay, let replayWorkout {
            return VenueSimulationPlan.makeReplay(venue: venue, workout: replayWorkout)
        }

        let effectiveTemplate: WorkoutTemplate
        let customGoal: TimeInterval?
        if usesDivisionOverride {
            effectiveTemplate = HyroxPresets.template(for: selectedDivision)
            customGoal = raceTarget?.division == selectedDivision
                ? raceTarget?.goalDurationSeconds
                : nil
        } else {
            effectiveTemplate = baseTemplate
            customGoal = raceTarget?.goalDurationSeconds
        }

        return VenueSimulationPlan.make(
            venue: venue,
            template: effectiveTemplate,
            customTotalGoalSeconds: customGoal
        )
    }
}
