//
//  ConfirmStartView.swift
//  HyroxSimWatch
//
//  Created by bbdyno on 4/7/26.
//

import SwiftUI
import HyroxCore
import HyroxPersistenceApple

struct ConfirmStartView: View {
    let template: WorkoutTemplate
    let persistence: PersistenceController
    let syncCoordinator: (any SyncCoordinator)?
    @Binding var navigationPath: NavigationPath
    @State private var showActive = false
    @State private var resolvedTemplate: WorkoutTemplate
    private let goalOverrideStore = TemplateGoalOverrideStore()

    init(
        template: WorkoutTemplate,
        persistence: PersistenceController,
        syncCoordinator: (any SyncCoordinator)?,
        navigationPath: Binding<NavigationPath>
    ) {
        self.template = template
        self.persistence = persistence
        self.syncCoordinator = syncCoordinator
        self._navigationPath = navigationPath
        self._resolvedTemplate = State(initialValue: TemplateGoalOverrideStore().resolvedTemplate(from: template))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                briefingCard

                Button {
                    showActive = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 13, weight: .black))
                        Text("Start Workout")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Capsule().fill(WatchTheme.voltGold))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
        .background(WatchTheme.backgroundObsidian.ignoresSafeArea())
        .onReceive(NotificationCenter.default.publisher(for: .hyroxTemplateGoalOverrideUpdated)) { _ in
            resolvedTemplate = goalOverrideStore.resolvedTemplate(from: template)
        }
        .navigationDestination(isPresented: $showActive) {
            ActiveWorkoutView(
                template: resolvedTemplate,
                persistence: persistence,
                syncCoordinator: syncCoordinator,
                navigationPath: $navigationPath
            )
            .navigationBarBackButtonHidden(true)
        }
    }

    private var briefingCard: some View {
        let total = Int(resolvedTemplate.estimatedDurationSeconds.rounded())
        let badge = WatchTheme.divisionBadge(for: resolvedTemplate.division)

        return VStack(spacing: 8) {
            if let badge {
                WatchFrostedPill(text: badge.label, tint: badge.tint, fontSize: 9, horizontalPadding: 8, verticalPadding: 3)
            } else if !resolvedTemplate.isBuiltIn {
                WatchFrostedPill(text: "CUSTOM", tint: WatchTheme.runCyan, fontSize: 9, horizontalPadding: 8, verticalPadding: 3)
            }

            Text(resolvedTemplate.isBuiltIn ? (resolvedTemplate.division?.displayName ?? resolvedTemplate.name) : resolvedTemplate.name)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.85)

            Text(rhythmSummaryText)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(WatchTheme.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            VStack(spacing: 2) {
                Text("GOAL")
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .foregroundStyle(WatchTheme.voltGold)
                    .tracking(0.8)

                Text(formatHMS(total))
                    .font(.system(size: 24, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .watchCard(cornerRadius: 16, glowColor: WatchTheme.voltGold)
    }

    private var rhythmSummaryText: String {
        let runs = resolvedTemplate.segments.filter { $0.type == .run }.count
        let stations = resolvedTemplate.segments.filter { $0.type == .station }.count
        if runs == 8 && stations == 8 {
            return "8×1km Run + 8 Stations"
        }
        if runs > 0 && stations > 0 {
            return "\(runs)×Run + \(stations) Stations"
        }
        if runs > 0 {
            return "\(runs)×Run"
        }
        return "\(stations) Stations"
    }

    private func formatHMS(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%d:%02d", m, s)
    }
}
