//
//  WatchHistoryView.swift
//  HyroxSimWatch
//
//  Created by bbdyno on 4/7/26.
//

import SwiftUI
import HyroxCore
import HyroxPersistenceApple

struct WatchHistoryView: View {
    let persistence: PersistenceController
    @State private var workouts: [CompletedWorkout] = []

    var body: some View {
        Group {
            if workouts.isEmpty {
                emptyStateView
            } else {
                List {
                    ForEach(workouts) { workout in
                        NavigationLink {
                            // onDone 없이 열어야 "상세" 제목 + 뒤로가기가 유지된다.
                            SummaryView(workout: workout)
                        } label: {
                            historyCard(for: workout)
                        }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 3, leading: 2, bottom: 3, trailing: 2))
                    }
                    .onDelete(perform: deleteWorkouts)
                }
                .listStyle(.plain)
            }
        }
        .background(WatchTheme.backgroundObsidian.ignoresSafeArea())
        .navigationTitle(HyroxSimWatchStrings.Localizable.Nav.history)
        .onAppear { reload() }
        .onReceive(NotificationCenter.default.publisher(for: .hyroxCompletedWorkoutsUpdated)) { _ in
            reload()
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 10) {
            Image(systemName: "figure.run")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(WatchTheme.voltGold)
            Text(HyroxSimWatchStrings.Localizable.History.empty)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(WatchTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .watchCard(cornerRadius: 16)
        .padding(.horizontal, 8)
    }

    private func historyCard(for workout: CompletedWorkout) -> some View {
        let badge = WatchTheme.divisionBadge(for: workout.division)
        let goalDelta = totalGoalDelta(for: workout)

        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Text(workout.templateName)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let badge {
                    WatchFrostedPill(
                        text: badge.label,
                        tint: badge.tint,
                        fontSize: 8,
                        horizontalPadding: 5,
                        verticalPadding: 2
                    )
                }
            }

            HStack(alignment: .center, spacing: 6) {
                Text(DurationFormatter.hms(workout.totalDuration))
                    .font(.system(size: 20, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(WatchTheme.voltGold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                if let goalDelta {
                    WatchFrostedPill(
                        text: DurationFormatter.signedMs(goalDelta),
                        tint: WatchTheme.deltaColor(for: goalDelta),
                        fontSize: 9,
                        horizontalPadding: 6,
                        verticalPadding: 2
                    )
                }
            }

            HStack {
                Text(RelativeDateFormatter.short(workout.finishedAt))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(WatchTheme.textSecondary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.28))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .watchCard(cornerRadius: 14)
    }

    private func totalGoalDelta(for workout: CompletedWorkout) -> TimeInterval? {
        let goals = workout.segments.compactMap(\.goalDurationSeconds)
        guard !goals.isEmpty else { return nil }
        return workout.totalDuration - goals.reduce(0, +)
    }

    private func deleteWorkouts(at offsets: IndexSet) {
        for index in offsets {
            try? persistence.deleteCompletedWorkout(id: workouts[index].id)
        }
        workouts.remove(atOffsets: offsets)
    }

    private func reload() {
        workouts = (try? persistence.fetchAllCompletedWorkouts()) ?? []
    }
}
