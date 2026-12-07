//
//  GoalIntelligenceTests.swift
//  HyroxKitTests
//
//  Created by bbdyno on 12/7/26.
//

import XCTest
@testable import HyroxCore

final class GoalIntelligenceTests: XCTestCase {

    // MARK: - Season Benchmark Catalog

    func testSeasonBenchmarkCatalogCoversAllNineDivisionsWithValidOrdering() {
        XCTAssertEqual(SeasonBenchmarkCatalog.all.count, 9)

        for division in HyroxDivision.allCases {
            let b = SeasonBenchmarkCatalog.benchmark(for: division)
            XCTAssertEqual(b.division, division)
            XCTAssertGreaterThan(b.worldRecordSeconds, 2400, "\(division) WR")
            XCTAssertLessThan(b.worldRecordSeconds, b.top5Seconds, "\(division) WR < top5")
            XCTAssertLessThan(b.top5Seconds, b.top10Seconds, "\(division) top5 < top10")
            XCTAssertLessThan(b.top10Seconds, b.top25Seconds, "\(division) top10 < top25")
            XCTAssertLessThan(b.top25Seconds, b.koreaEventAvgSeconds, "\(division) top25 < koreaAvg")
            XCTAssertLessThan(b.koreaEventAvgSeconds, b.medianSeconds, "\(division) koreaAvg < median")
        }
    }

    func testVerifiedSeason89WorldRecordsAndAnchors() {
        let menPro = SeasonBenchmarkCatalog.benchmark(for: .menProSingle)
        XCTAssertEqual(menPro.worldRecordSeconds, 3119)

        let womenPro = SeasonBenchmarkCatalog.benchmark(for: .womenProSingle)
        XCTAssertEqual(womenPro.worldRecordSeconds, 3265)

        let menOpen = SeasonBenchmarkCatalog.benchmark(for: .menOpenSingle)
        XCTAssertEqual(menOpen.worldRecordSeconds, 3038)
        XCTAssertEqual(menOpen.top5Seconds, 3960)
        XCTAssertEqual(menOpen.top10Seconds, 4211)
        XCTAssertEqual(menOpen.top25Seconds, 4680)
        XCTAssertEqual(menOpen.medianSeconds, 5269)
        XCTAssertEqual(menOpen.koreaEventAvgSeconds, 5094)

        let menProDouble = SeasonBenchmarkCatalog.benchmark(for: .menProDouble)
        XCTAssertEqual(menProDouble.worldRecordSeconds, 2861)

        let womenProDouble = SeasonBenchmarkCatalog.benchmark(for: .womenProDouble)
        XCTAssertEqual(womenProDouble.worldRecordSeconds, 3131)

        let mixed = SeasonBenchmarkCatalog.benchmark(for: .mixedDouble)
        XCTAssertEqual(mixed.worldRecordSeconds, 3060)
        XCTAssertEqual(mixed.top10Seconds, 4106)
        XCTAssertEqual(mixed.medianSeconds, 4986)
        XCTAssertEqual(mixed.koreaEventAvgSeconds, 4860)
    }

    // MARK: - Presets & Percentiles

    func testPresetsAreOrderedFastestToSlowestForAllDivisions() {
        for division in HyroxDivision.allCases {
            let presets = GoalIntelligenceEngine.presets(for: division)
            XCTAssertEqual(presets.count, 5, "\(division)")
            XCTAssertEqual(presets.map(\.id), ["top5", "top10", "top25", "koreaAvg", "median"])

            for index in 1..<presets.count {
                XCTAssertLessThan(
                    presets[index - 1].targetSeconds,
                    presets[index].targetSeconds,
                    "\(division) preset ordering"
                )
                XCTAssertLessThan(
                    presets[index - 1].estimatedTopPercent,
                    presets[index].estimatedTopPercent,
                    "\(division) percentile ordering"
                )
            }
        }
    }

    func testPercentileEstimationIsMonotonicAndUsesDatasetWhenProvided() throws {
        let dataset = try PaceReferenceLoader.loadBundledPaceData().dataset(for: .menOpenSingle)

        var previous = 0.0
        for seconds in stride(from: 3100.0, through: 9000.0, by: 250.0) {
            let pct = GoalIntelligenceEngine.estimatedTopPercent(for: seconds, division: .menOpenSingle)
            XCTAssertGreaterThanOrEqual(pct, previous)
            previous = pct
        }

        let datasetTop10 = Double(dataset.goalSeconds(atPercentile: 10.0))
        let pctFromDataset = GoalIntelligenceEngine.estimatedTopPercent(
            for: datasetTop10,
            division: .menOpenSingle,
            dataset: dataset
        )
        XCTAssertEqual(pctFromDataset, 10.0, accuracy: 0.25)
    }

    // MARK: - Venue-Aware Smart Budget

    func testBudgetSumMatchesTotalGoalAndSegmentsForAllDivisions() throws {
        let planner = try PaceReferenceLoader.loadPacePlanner()
        let dataset = try PaceReferenceLoader.loadBundledPaceData().dataset(for: .menOpenSingle)
        let kintex = VenueCatalog.venue(withId: "seoul-kintex")

        for division in HyroxDivision.allCases {
            let goal = SeasonBenchmarkCatalog.benchmark(for: division).top25Seconds
            let budget = GoalIntelligenceEngine.budget(
                totalGoalSeconds: goal,
                division: division,
                venue: kintex,
                dataset: division == .menOpenSingle ? dataset : nil,
                planner: planner
            )

            XCTAssertEqual(budget.totalGoalSeconds, goal, accuracy: 0.001)
            XCTAssertEqual(
                budget.runTotalSeconds + budget.roxZoneTotalSeconds + budget.stationTotalSeconds,
                budget.totalGoalSeconds,
                accuracy: 0.001,
                "\(division) component total"
            )
            XCTAssertEqual(budget.runSegmentTargets.count, 8)
            XCTAssertEqual(budget.runSegmentTargets.reduce(0, +), budget.runTotalSeconds, accuracy: 0.001)
            XCTAssertEqual(budget.stationTargets.count, 8)
            XCTAssertEqual(budget.stationTargets.values.reduce(0, +), budget.stationTotalSeconds, accuracy: 0.001)
            XCTAssertGreaterThan(budget.averageRunPacePerKmSeconds, 120)
        }
    }

    func testVenueAwareRoxzoneScalingKintexVsMumbaiVsRome() throws {
        let kintex = try XCTUnwrap(VenueCatalog.venue(withId: "seoul-kintex"))
        let mumbai = try XCTUnwrap(VenueCatalog.venue(withId: "mumbai-official"))
        let rome = try XCTUnwrap(VenueCatalog.venue(withId: "rome-official"))

        let goal: TimeInterval = 5400 // 1:30:00
        let kintexBudget = GoalIntelligenceEngine.budget(totalGoalSeconds: goal, division: .menOpenSingle, venue: kintex)
        let mumbaiBudget = GoalIntelligenceEngine.budget(totalGoalSeconds: goal, division: .menOpenSingle, venue: mumbai)
        let romeBudget = GoalIntelligenceEngine.budget(totalGoalSeconds: goal, division: .menOpenSingle, venue: rome)

        // Mumbai has shorter pure run (7540m) -> larger ROXZONE transit corridor (clamped 1.32x)
        // KINTEX has 8000m pure run -> 1.0x standard ROXZONE
        // Rome has longer pure run (8340m) -> smaller ROXZONE share (clamped 0.78x)
        XCTAssertGreaterThan(mumbaiBudget.roxZoneTotalSeconds, kintexBudget.roxZoneTotalSeconds)
        XCTAssertGreaterThan(kintexBudget.roxZoneTotalSeconds, romeBudget.roxZoneTotalSeconds)

        XCTAssertEqual(
            mumbaiBudget.roxZoneTotalSeconds / kintexBudget.roxZoneTotalSeconds,
            1.32,
            accuracy: 0.02
        )
        XCTAssertEqual(
            romeBudget.roxZoneTotalSeconds / kintexBudget.roxZoneTotalSeconds,
            0.78,
            accuracy: 0.02
        )

        // Run segment targets reflect KINTEX Run 1 (920m) < Run 8 (1020m)
        XCTAssertLessThan(kintexBudget.runSegmentTargets[0], kintexBudget.runSegmentTargets[7])
    }

    func testApplyingBudgetTo31And16SegmentTemplatesPreservesGoalSum() {
        let budget = GoalIntelligenceEngine.budget(
            totalGoalSeconds: 5100,
            division: .menOpenSingle,
            venue: VenueCatalog.venue(withId: "seoul-kintex")
        )

        let template31 = HyroxPresets.template(for: .menOpenSingle)
        XCTAssertEqual(template31.segments.count, 31)
        let budgeted31 = budget.applyingBudget(to: template31)
        XCTAssertEqual(budgeted31.estimatedDurationSeconds, 5100, accuracy: 0.001)
        XCTAssertEqual(budget.makeSegmentGoalOverrides(for: template31).count, 31)

        let template16 = template31.settingUsesRoxZone(false)
        XCTAssertEqual(template16.segments.count, 16)
        let budgeted16 = budget.applyingBudget(to: template16)
        XCTAssertEqual(budgeted16.estimatedDurationSeconds, 5100, accuracy: 0.001)
        XCTAssertEqual(budget.makeSegmentGoalOverrides(for: template16).count, 16)
    }
}
