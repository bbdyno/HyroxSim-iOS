//
//  SummaryView.swift
//  HyroxSimWatch
//
//  Created by bbdyno on 4/7/26.
//

import SwiftUI
import HyroxCore

struct SummaryView: View {
    let workout: CompletedWorkout
    /// 로컬 저장 실패 표시. 결과는 체크포인트로 남아 다음 실행에서 저장을 재시도한다.
    var saveFailed: Bool = false
    var onDone: (() -> Void)? = nil

    private var totalGoal: TimeInterval? {
        let values = workout.segments.compactMap(\.goalDurationSeconds)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +)
    }

    private var runTotalDuration: TimeInterval {
        workout.runSegments.reduce(0) { $0 + $1.activeDuration }
    }

    private var roxTotalDuration: TimeInterval {
        workout.roxZoneSegments.reduce(0) { $0 + $1.activeDuration }
    }

    private var stationTotalDuration: TimeInterval {
        workout.stationSegments.reduce(0) { $0 + $1.activeDuration }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                wristPosterCard

                if saveFailed {
                    saveFailedRow
                }

                splitBreakdownPods

                heartSummaryCard

                ForEach(Array(workout.segments.enumerated()), id: \.element.id) { index, record in
                    segmentCard(for: record, at: index)
                }

                if let onDone {
                    Button {
                        onDone()
                    } label: {
                        Text("Done")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(WatchTheme.voltGold))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 6)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
        }
        .background(WatchTheme.backgroundObsidian.ignoresSafeArea())
        .navigationTitle(onDone != nil ? HyroxSimWatchStrings.Localizable.Nav.complete : HyroxSimWatchStrings.Localizable.Nav.detail)
        .navigationBarBackButtonHidden(onDone != nil)
    }

    // MARK: - Wrist Poster Card

    private var wristPosterCard: some View {
        let badge = WatchTheme.divisionBadge(for: workout.division)

        return VStack(spacing: 6) {
            HStack(spacing: 6) {
                WatchFrostedPill(
                    text: "FINISH",
                    tint: WatchTheme.voltGold,
                    fontSize: 9,
                    horizontalPadding: 8,
                    verticalPadding: 3,
                    glow: true
                )

                if let badge {
                    WatchFrostedPill(
                        text: badge.label,
                        tint: badge.tint,
                        fontSize: 8,
                        horizontalPadding: 6,
                        verticalPadding: 2
                    )
                }
            }

            Text(DurationFormatter.hms(workout.totalDuration))
                .font(.system(size: 32, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .minimumScaleFactor(0.75)
                .lineLimit(1)

            if let totalGoal {
                let delta = workout.totalDuration - totalGoal
                let deltaColor = WatchTheme.deltaColor(for: delta)
                WatchFrostedPill(
                    text: DurationFormatter.signedMs(delta),
                    tint: deltaColor,
                    fontSize: 12,
                    horizontalPadding: 10,
                    verticalPadding: 3,
                    glow: true
                )
            }

            Text(workout.templateName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(WatchTheme.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .watchCard(cornerRadius: 16, glowColor: WatchTheme.voltGold)
    }

    // MARK: - Split Breakdown Pods

    private var splitBreakdownPods: some View {
        HStack(spacing: 6) {
            splitPod(
                label: "RUN",
                duration: runTotalDuration,
                color: WatchTheme.runCyan
            )
            splitPod(
                label: "ROX",
                duration: roxTotalDuration,
                color: WatchTheme.roxCoral
            )
            splitPod(
                label: "STN",
                duration: stationTotalDuration,
                color: WatchTheme.stationGold
            )
        }
    }

    private func splitPod(label: String, duration: TimeInterval, color: Color) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                Circle()
                    .fill(color)
                    .frame(width: 5, height: 5)
                Text(label)
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .foregroundStyle(color)
            }

            Text(WatchTheme.compactDuration(duration))
                .font(.system(size: 12, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .watchCard(cornerRadius: 14)
    }

    // MARK: - Save Warning & Heart Rate

    private var saveFailedRow: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 11, weight: .bold))
            Text(HyroxSimWatchStrings.Localizable.Summary.saveFailed)
                .font(.system(size: 11, weight: .bold))
                .multilineTextAlignment(.leading)
        }
        .foregroundStyle(WatchTheme.destructiveSoft)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .watchCard(cornerRadius: 14, glowColor: WatchTheme.destructiveSoft)
    }

    private var heartSummaryCard: some View {
        HStack(spacing: 10) {
            heartMetric(label: "AVG", value: workout.averageHeartRate.map(String.init) ?? "—")
            Rectangle()
                .fill(Color.white.opacity(0.10))
                .frame(width: 0.5, height: 18)
            heartMetric(label: "MAX", value: workout.maxHeartRate.map(String.init) ?? "—")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .watchCard(cornerRadius: 14)
    }

    private func heartMetric(label: String, value: String) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 9, weight: .black, design: .rounded))
                .foregroundStyle(WatchTheme.textSecondary)
            Image(systemName: "heart.fill")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(WatchTheme.coralAmber)
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Segment Cards

    private func segmentCard(for record: SegmentRecord, at index: Int) -> some View {
        let phaseColor = WatchTheme.phaseColor(for: record.type)
        let isStation = record.type == .station
        let isRox = record.type == .roxZone

        return VStack(spacing: 5) {
            HStack(spacing: 6) {
                if isStation {
                    let stationIndex = workout.segments[0...index].filter { $0.type == .station }.count
                    WatchFrostedPill(
                        text: String(format: "%02d", stationIndex),
                        tint: WatchTheme.stationGold,
                        fontSize: 9,
                        horizontalPadding: 5,
                        verticalPadding: 2
                    )
                } else {
                    Circle()
                        .fill(phaseColor)
                        .frame(width: 6, height: 6)
                }

                Text(segmentLabel(for: record))
                    .font(.system(size: 13, weight: isStation ? .bold : .semibold))
                    .foregroundStyle(isRox ? WatchTheme.textSecondary : .white)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Text(WatchTheme.compactDuration(record.activeDuration))
                    .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(isRox ? WatchTheme.textSecondary : .white)
            }

            if let goal = record.goalDurationSeconds {
                let delta = record.activeDuration - goal
                HStack {
                    Text(DurationFormatter.signedMs(delta))
                        .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(WatchTheme.deltaColor(for: delta))
                    Spacer()
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .watchCard(cornerRadius: 14)
    }

    private func segmentLabel(for record: SegmentRecord) -> String {
        switch record.type {
        case .run: return "Run"
        case .roxZone: return "Rox Zone"
        case .station: return workout.resolvedStationDisplayName(for: record) ?? "Station"
        }
    }
}
