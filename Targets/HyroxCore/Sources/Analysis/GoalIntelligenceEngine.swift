//
//  GoalIntelligenceEngine.swift
//  HyroxCore
//
//  Created by bbdyno on 12/7/26.
//

import Foundation

/// Verified Season 8–9 (2025–2026) benchmark anchors and world records for one HYROX division.
public struct DivisionSeasonBenchmark: Equatable, Sendable {
    public let division: HyroxDivision
    public let worldRecordSeconds: TimeInterval
    public let worldRecordNote: String
    public let top5Seconds: TimeInterval
    public let top10Seconds: TimeInterval
    public let top25Seconds: TimeInterval
    public let medianSeconds: TimeInterval
    public let koreaEventAvgSeconds: TimeInterval
    public let koreaEventNote: String

    public init(
        division: HyroxDivision,
        worldRecordSeconds: TimeInterval,
        worldRecordNote: String,
        top5Seconds: TimeInterval,
        top10Seconds: TimeInterval,
        top25Seconds: TimeInterval,
        medianSeconds: TimeInterval,
        koreaEventAvgSeconds: TimeInterval,
        koreaEventNote: String
    ) {
        self.division = division
        self.worldRecordSeconds = worldRecordSeconds
        self.worldRecordNote = worldRecordNote
        self.top5Seconds = top5Seconds
        self.top10Seconds = top10Seconds
        self.top25Seconds = top25Seconds
        self.medianSeconds = medianSeconds
        self.koreaEventAvgSeconds = koreaEventAvgSeconds
        self.koreaEventNote = koreaEventNote
    }
}

/// Verified Season 8–9 global benchmarks & world records across all 9 official HYROX divisions.
public enum SeasonBenchmarkCatalog {

    public static let all: [DivisionSeasonBenchmark] = HyroxDivision.allCases.map { benchmark(for: $0) }

    public static func benchmark(for division: HyroxDivision) -> DivisionSeasonBenchmark {
        switch division {
        case .menProSingle:
            return DivisionSeasonBenchmark(
                division: .menProSingle,
                worldRecordSeconds: 3119,
                worldRecordNote: "51:59 · Warsaw Major 2026",
                top5Seconds: 3750,
                top10Seconds: 3950,
                top25Seconds: 4380,
                medianSeconds: 4850,
                koreaEventAvgSeconds: 4770,
                koreaEventNote: "1:19:30 · HYROX Korea S8–S9"
            )
        case .womenProSingle:
            return DivisionSeasonBenchmark(
                division: .womenProSingle,
                worldRecordSeconds: 3265,
                worldRecordNote: "54:25 · Warsaw Major 2026",
                top5Seconds: 4140,
                top10Seconds: 4380,
                top25Seconds: 4830,
                medianSeconds: 5340,
                koreaEventAvgSeconds: 5220,
                koreaEventNote: "1:27:00 · HYROX Korea S8–S9"
            )
        case .menOpenSingle:
            return DivisionSeasonBenchmark(
                division: .menOpenSingle,
                worldRecordSeconds: 3038,
                worldRecordNote: "50:38 · Season 8–9 WR",
                top5Seconds: 3960,
                top10Seconds: 4211,
                top25Seconds: 4680,
                medianSeconds: 5269,
                koreaEventAvgSeconds: 5094,
                koreaEventNote: "1:24:54 · HYROX Seoul S9"
            )
        case .womenOpenSingle:
            return DivisionSeasonBenchmark(
                division: .womenOpenSingle,
                worldRecordSeconds: 3338,
                worldRecordNote: "55:38 · Season 8–9 WR",
                top5Seconds: 4410,
                top10Seconds: 4688,
                top25Seconds: 5190,
                medianSeconds: 5768,
                koreaEventAvgSeconds: 5580,
                koreaEventNote: "1:33:00 · HYROX Seoul S9"
            )
        case .menProDouble:
            return DivisionSeasonBenchmark(
                division: .menProDouble,
                worldRecordSeconds: 2861,
                worldRecordNote: "47:41 · London EMEA 2026",
                top5Seconds: 3510,
                top10Seconds: 3750,
                top25Seconds: 4170,
                medianSeconds: 4650,
                koreaEventAvgSeconds: 4560,
                koreaEventNote: "1:16:00 · HYROX Korea S8–S9"
            )
        case .womenProDouble:
            return DivisionSeasonBenchmark(
                division: .womenProDouble,
                worldRecordSeconds: 3131,
                worldRecordNote: "52:11 · Warsaw 2026",
                top5Seconds: 3960,
                top10Seconds: 4230,
                top25Seconds: 4680,
                medianSeconds: 5190,
                koreaEventAvgSeconds: 5070,
                koreaEventNote: "1:24:30 · HYROX Korea S8–S9"
            )
        case .menOpenDouble:
            return DivisionSeasonBenchmark(
                division: .menOpenDouble,
                worldRecordSeconds: 2910,
                worldRecordNote: "48:30 · Season 8–9 WR",
                top5Seconds: 3630,
                top10Seconds: 3870,
                top25Seconds: 4320,
                medianSeconds: 4830,
                koreaEventAvgSeconds: 4680,
                koreaEventNote: "1:18:00 · HYROX Korea S8–S9"
            )
        case .womenOpenDouble:
            return DivisionSeasonBenchmark(
                division: .womenOpenDouble,
                worldRecordSeconds: 3240,
                worldRecordNote: "54:00 · Season 8–9 WR",
                top5Seconds: 4080,
                top10Seconds: 4350,
                top25Seconds: 4830,
                medianSeconds: 5370,
                koreaEventAvgSeconds: 5220,
                koreaEventNote: "1:27:00 · HYROX Korea S8–S9"
            )
        case .mixedDouble:
            return DivisionSeasonBenchmark(
                division: .mixedDouble,
                worldRecordSeconds: 3060,
                worldRecordNote: "51:00 · Season 8–9 WR",
                top5Seconds: 3870,
                top10Seconds: 4106,
                top25Seconds: 4530,
                medianSeconds: 4986,
                koreaEventAvgSeconds: 4860,
                koreaEventNote: "1:21:00 · HYROX Korea S8–S9"
            )
        }
    }
}

/// A 1-tap smart goal tier derived from Season 8–9 global benchmarks.
public struct GoalPresetOption: Identifiable, Equatable, Sendable {
    public let id: String
    public let badgeText: String
    public let title: String
    public let targetSeconds: TimeInterval
    public let estimatedTopPercent: Double

    public init(
        id: String,
        badgeText: String,
        title: String,
        targetSeconds: TimeInterval,
        estimatedTopPercent: Double
    ) {
        self.id = id
        self.badgeText = badgeText
        self.title = title
        self.targetSeconds = targetSeconds
        self.estimatedTopPercent = estimatedTopPercent
    }
}

/// Venue-aware target time allocation across 8 runs, ROXZONE transitions, and 8 stations.
public struct GoalSplitBudget: Equatable, Sendable {
    public let totalGoalSeconds: TimeInterval
    public let estimatedTopPercent: Double
    public let worldRecordSeconds: TimeInterval
    public let koreaEventAverageSeconds: TimeInterval
    public let runTotalSeconds: TimeInterval
    public let roxZoneTotalSeconds: TimeInterval
    public let stationTotalSeconds: TimeInterval
    public let averageRunPacePerKmSeconds: TimeInterval
    public let runSegmentTargets: [TimeInterval]
    public let stationTargets: [StationKind: TimeInterval]

    public init(
        totalGoalSeconds: TimeInterval,
        estimatedTopPercent: Double,
        worldRecordSeconds: TimeInterval,
        koreaEventAverageSeconds: TimeInterval,
        runTotalSeconds: TimeInterval,
        roxZoneTotalSeconds: TimeInterval,
        stationTotalSeconds: TimeInterval,
        averageRunPacePerKmSeconds: TimeInterval,
        runSegmentTargets: [TimeInterval],
        stationTargets: [StationKind: TimeInterval]
    ) {
        self.totalGoalSeconds = totalGoalSeconds
        self.estimatedTopPercent = estimatedTopPercent
        self.worldRecordSeconds = worldRecordSeconds
        self.koreaEventAverageSeconds = koreaEventAverageSeconds
        self.runTotalSeconds = runTotalSeconds
        self.roxZoneTotalSeconds = roxZoneTotalSeconds
        self.stationTotalSeconds = stationTotalSeconds
        self.averageRunPacePerKmSeconds = averageRunPacePerKmSeconds
        self.runSegmentTargets = runSegmentTargets
        self.stationTargets = stationTargets
    }

    /// Maps segment IDs of `template` to the calculated target durations.
    public func makeSegmentGoalOverrides(for template: WorkoutTemplate) -> [UUID: TimeInterval] {
        let budgeted = applyingBudget(to: template)
        var overrides: [UUID: TimeInterval] = [:]
        overrides.reserveCapacity(budgeted.segments.count)
        for segment in budgeted.segments {
            if let goal = segment.goalDurationSeconds {
                overrides[segment.id] = goal
            }
        }
        return overrides
    }

    /// Returns a copy of `template` with segment goals populated from this budget.
    ///
    /// Supports both 31-segment templates (with ROX Zones) and 16-segment templates
    /// (without ROX Zones, folding ROX transition budget into the 8 run blocks).
    public func applyingBudget(to template: WorkoutTemplate) -> WorkoutTemplate {
        var copy = template
        let roxIndices = copy.segments.indices.filter { copy.segments[$0].type == .roxZone }
        let hasSeparateRox = copy.usesRoxZone && !roxIndices.isEmpty

        let effectiveRunTargets: [TimeInterval]
        if hasSeparateRox {
            effectiveRunTargets = runSegmentTargets
        } else {
            let blockRox = GoalIntelligenceEngine.apportionSeconds(
                roxZoneTotalSeconds,
                weights: PacePlanner.blockRoxZoneCounts.map(Double.init)
            )
            effectiveRunTargets = zip(runSegmentTargets, blockRox).map { $0.0 + $0.1 }
        }

        let roxPerZoneTargets: [TimeInterval] = hasSeparateRox
            ? GoalIntelligenceEngine.apportionSeconds(
                roxZoneTotalSeconds,
                weights: Array(repeating: 1.0, count: roxIndices.count)
            )
            : []

        var runCursor = 0
        var roxCursor = 0
        for index in copy.segments.indices {
            switch copy.segments[index].type {
            case .run:
                if runCursor < effectiveRunTargets.count {
                    copy.segments[index].goalDurationSeconds = effectiveRunTargets[runCursor]
                    runCursor += 1
                }
            case .roxZone:
                if roxCursor < roxPerZoneTargets.count {
                    copy.segments[index].goalDurationSeconds = roxPerZoneTargets[roxCursor]
                    roxCursor += 1
                } else {
                    copy.segments[index].goalDurationSeconds = 0
                }
            case .station:
                if let kind = copy.segments[index].stationKind,
                   let target = stationTargets[kind] {
                    copy.segments[index].goalDurationSeconds = target
                }
            }
        }
        return copy
    }
}

/// Computes Season 8–9 smart goal presets, percentile estimates, and venue-aware split budgets.
public enum GoalIntelligenceEngine {

    /// Standard HYROX station share weights summing to 1.0.
    private static let defaultStationWeights: [(StationKind, Double)] = [
        (.skiErg, 0.112),
        (.sledPush, 0.096),
        (.sledPull, 0.122),
        (.burpeeBroadJumps, 0.134),
        (.rowing, 0.118),
        (.farmersCarry, 0.072),
        (.sandbagLunges, 0.158),
        (.wallBalls, 0.188)
    ]

    /// Returns 5 Season 8–9 smart goal tiers ordered from fastest to slowest target time.
    public static func presets(
        for division: HyroxDivision,
        dataset: PaceDataset? = nil
    ) -> [GoalPresetOption] {
        let benchmark = SeasonBenchmarkCatalog.benchmark(for: division)
        let koreaPct = estimatedTopPercent(
            for: benchmark.koreaEventAvgSeconds,
            division: division,
            dataset: dataset
        )
        let options = [
            GoalPresetOption(
                id: "top5",
                badgeText: "TOP 5% ELITE",
                title: "상위 5% 엘리트",
                targetSeconds: benchmark.top5Seconds,
                estimatedTopPercent: 5.0
            ),
            GoalPresetOption(
                id: "top10",
                badgeText: "TOP 10%",
                title: "상위 10%",
                targetSeconds: benchmark.top10Seconds,
                estimatedTopPercent: 10.0
            ),
            GoalPresetOption(
                id: "top25",
                badgeText: "TOP 25%",
                title: "상위 25%",
                targetSeconds: benchmark.top25Seconds,
                estimatedTopPercent: 25.0
            ),
            GoalPresetOption(
                id: "koreaAvg",
                badgeText: "🇰🇷 서울 S9 평균",
                title: "한국 대회 평균",
                targetSeconds: benchmark.koreaEventAvgSeconds,
                estimatedTopPercent: koreaPct
            ),
            GoalPresetOption(
                id: "median",
                badgeText: "MEDIAN 50%",
                title: "글로벌 중앙값",
                targetSeconds: benchmark.medianSeconds,
                estimatedTopPercent: 50.0
            )
        ]
        return options.sorted { $0.targetSeconds < $1.targetSeconds }
    }

    /// Estimates the global top percentile (0.05–99.9, lower is faster) for a finish time.
    ///
    /// Uses `PaceDataset` when supplied for the matching division; otherwise smoothly
    /// interpolates across the Season 8–9 benchmark anchors.
    public static func estimatedTopPercent(
        for finishSeconds: TimeInterval,
        division: HyroxDivision,
        dataset: PaceDataset? = nil
    ) -> Double {
        let clampedSeconds = max(finishSeconds, 1)

        if let dataset, dataset.division == division,
           let curve = PercentileCurve(percentiles: dataset.gridP, seconds: dataset.overallS) {
            return curve.topPercent(forSeconds: clampedSeconds).value
        }

        let b = SeasonBenchmarkCatalog.benchmark(for: division)
        let tailStep = max(b.medianSeconds - b.top25Seconds, 300)
        let anchors: [(seconds: Double, percent: Double)] = [
            (b.worldRecordSeconds, 0.05),
            (b.top5Seconds, 5.0),
            (b.top10Seconds, 10.0),
            (b.top25Seconds, 25.0),
            (b.medianSeconds, 50.0),
            (b.medianSeconds + tailStep * 1.15, 75.0),
            (b.medianSeconds + tailStep * 2.40, 90.0),
            (b.medianSeconds + tailStep * 4.50, 99.9)
        ]

        if clampedSeconds <= anchors[0].seconds {
            return anchors[0].percent
        }
        if clampedSeconds >= anchors[anchors.count - 1].seconds {
            return anchors[anchors.count - 1].percent
        }

        for index in 1..<anchors.count {
            let lower = anchors[index - 1]
            let upper = anchors[index]
            if clampedSeconds <= upper.seconds {
                let span = upper.seconds - lower.seconds
                let fraction = span > 0 ? (clampedSeconds - lower.seconds) / span : 0
                return lower.percent + fraction * (upper.percent - lower.percent)
            }
        }
        return 99.9
    }

    /// Builds a venue-aware split budget whose Run + ROXZONE + Station totals sum to `totalGoalSeconds`.
    public static func budget(
        totalGoalSeconds: TimeInterval,
        division: HyroxDivision,
        venue: HyroxVenue? = nil,
        dataset: PaceDataset? = nil,
        planner: PacePlanner? = nil
    ) -> GoalSplitBudget {
        let safeGoal = max(totalGoalSeconds, 60)
        let benchmark = SeasonBenchmarkCatalog.benchmark(for: division)
        let topPercent = estimatedTopPercent(for: safeGoal, division: division, dataset: dataset)

        let runDistances: [Int]
        if let venue, venue.runDistancesMeters.count == 8,
           venue.runDistancesMeters.allSatisfy({ $0 > 0 }) {
            runDistances = venue.runDistancesMeters
        } else {
            runDistances = Array(repeating: 1000, count: 8)
        }
        let pureRunSum = max(runDistances.reduce(0, +), 1000)

        // Venue-aware Roxzone scaling: standard 700 m transition corridor = 1.0x.
        let roxMeters = max(360.0, min(1200.0, 8700.0 - Double(pureRunSum)))
        let venueRoxScale = min(max(roxMeters / 700.0, 0.78), 1.32)
        let roxZoneTotalSeconds = min(
            max((safeGoal * 0.068 * venueRoxScale).rounded(), 1.0),
            (safeGoal * 0.20).rounded()
        )

        let plannerPlan = planner?.computePlan(
            goalTotalS: Int(safeGoal.rounded()),
            division: division,
            mode: .adaptive
        )

        let stationTotalSeconds: TimeInterval
        var stationWeights = defaultStationWeights

        if let plan = plannerPlan, plan.isApplicable, plan.stationTotal > 0 {
            let maxAllowedStation = safeGoal - roxZoneTotalSeconds - (safeGoal * 0.25)
            stationTotalSeconds = min(Double(plan.stationTotal), max(60.0, maxAllowedStation))
            let plannerStationWeights: [(StationKind, Double)] = StationKind.standardOrder.map { kind in
                let value = kind.dataKey.flatMap { plan.stationTimes[$0] }.map(Double.init) ?? 1.0
                return (kind, max(value, 1.0))
            }
            stationWeights = plannerStationWeights
        } else {
            let baseStationFraction = division.isDoubles ? 0.375 : 0.437
            stationTotalSeconds = min(
                (safeGoal * baseStationFraction).rounded(),
                max(60.0, safeGoal - roxZoneTotalSeconds - safeGoal * 0.25)
            )
        }

        let runTotalSeconds = max(0, safeGoal - roxZoneTotalSeconds - stationTotalSeconds)
        let avgPacePerKm = runTotalSeconds / (Double(pureRunSum) / 1000.0)

        let runSegmentTargets = apportionSeconds(
            runTotalSeconds,
            weights: runDistances.map(Double.init)
        )

        let stationApportioned = apportionSeconds(
            stationTotalSeconds,
            weights: stationWeights.map(\.1)
        )
        var stationTargets: [StationKind: TimeInterval] = [:]
        stationTargets.reserveCapacity(stationWeights.count)
        for (index, item) in stationWeights.enumerated() where index < stationApportioned.count {
            stationTargets[item.0] = stationApportioned[index]
        }

        return GoalSplitBudget(
            totalGoalSeconds: safeGoal,
            estimatedTopPercent: topPercent,
            worldRecordSeconds: benchmark.worldRecordSeconds,
            koreaEventAverageSeconds: benchmark.koreaEventAvgSeconds,
            runTotalSeconds: runTotalSeconds,
            roxZoneTotalSeconds: roxZoneTotalSeconds,
            stationTotalSeconds: stationTotalSeconds,
            averageRunPacePerKmSeconds: avgPacePerKm,
            runSegmentTargets: runSegmentTargets,
            stationTargets: stationTargets
        )
    }

    /// Apportions `total` seconds across positive `weights`, preserving exact sum.
    static func apportionSeconds(_ total: TimeInterval, weights: [Double]) -> [TimeInterval] {
        guard !weights.isEmpty else { return [] }
        let safeWeights = weights.map { ($0.isFinite && $0 > 0) ? $0 : 1.0 }
        let weightSum = safeWeights.reduce(0, +)
        guard weightSum > 0 else {
            return Array(repeating: total / Double(weights.count), count: weights.count)
        }

        let roundedIntTotal = Int(total.rounded())
        if abs(total - Double(roundedIntTotal)) < 1e-6 {
            let exact = safeWeights.map { Double(roundedIntTotal) * $0 / weightSum }
            return PaceInterpolation.apportion(exact, total: roundedIntTotal).map(TimeInterval.init)
        } else {
            return safeWeights.map { total * $0 / weightSum }
        }
    }
}
