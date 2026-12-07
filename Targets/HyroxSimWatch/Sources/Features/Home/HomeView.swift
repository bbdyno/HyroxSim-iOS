//
//  HomeView.swift
//  HyroxSimWatch
//
//  Created by bbdyno on 4/7/26.
//

import SwiftUI
import HyroxCore
import HyroxPersistenceApple

/// watchOS Command Deck — APEX CARBON Obsidian & Volt-Gold.
/// NavigationPath를 관리하여 운동 완료 시 홈으로 직접 복귀.
struct HomeView: View {
    let persistence: PersistenceController
    let syncCoordinator: (any SyncCoordinator)?
    @State private var customTemplates: [WorkoutTemplate] = []
    @State private var navigationPath = NavigationPath()
    @State private var overrideRefresh = 0
    @State private var raceTarget: RaceTarget?
    private let goalOverrideStore = TemplateGoalOverrideStore()

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(spacing: 8) {
                    if let raceTarget {
                        raceCountdownCard(raceTarget)
                    }

                    if !customTemplates.isEmpty {
                        sectionHeader("SAVED TEMPLATES")
                        ForEach(customTemplates) { template in
                            NavigationLink(value: template) {
                                presetCard(template)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    sectionHeader("HYROX PRESETS")
                    ForEach(HyroxPresets.all) { template in
                        let resolved = goalOverrideStore.resolvedTemplate(from: template)
                        NavigationLink(value: resolved) {
                            presetCard(resolved)
                        }
                        .buttonStyle(.plain)
                        .id("\(template.id)-\(overrideRefresh)")
                    }

                    NavigationLink {
                        WatchHistoryView(persistence: persistence)
                    } label: {
                        historyCard
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
                .padding(.horizontal, 6)
                .padding(.bottom, 8)
            }
            .background(WatchTheme.backgroundObsidian.ignoresSafeArea())
            .navigationTitle("HYROX")
            .navigationDestination(for: WorkoutTemplate.self) { template in
                ConfirmStartView(
                    template: template,
                    persistence: persistence,
                    syncCoordinator: syncCoordinator,
                    navigationPath: $navigationPath
                )
            }
            .onAppear {
                customTemplates = (try? persistence.fetchAllTemplates()) ?? []
                reloadRaceTarget()
            }
            .onReceive(NotificationCenter.default.publisher(for: .hyroxTemplateGoalOverrideUpdated)) { _ in
                overrideRefresh &+= 1
            }
            .onReceive(NotificationCenter.default.publisher(for: .hyroxCustomTemplatesUpdated)) { _ in
                customTemplates = (try? persistence.fetchAllTemplates()) ?? []
            }
            .onReceive(NotificationCenter.default.publisher(for: .hyroxRaceTargetUpdated)) { _ in
                reloadRaceTarget()
            }
        }
    }

    /// 다가오는 대회만 읽는다. 지난 대회는 폰 히스토리용이라 워치에는 띄우지 않는다.
    private func reloadRaceTarget() {
        raceTarget = try? persistence.fetchUpcomingRaceTarget()
    }

    /// 홈 최상단 D-Day Command 카드. 워치는 편집을 못 하므로 읽기 전용이다.
    private func raceCountdownCard(_ target: RaceTarget) -> some View {
        let days = target.daysRemaining()
        let dDay = days == 0
            ? HyroxSimWatchStrings.Localizable.RaceTarget.dday
            : "D-\(days)"

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                WatchFrostedPill(
                    text: dDay,
                    tint: WatchTheme.voltGold,
                    fontSize: 10,
                    horizontalPadding: 8,
                    verticalPadding: 3,
                    glow: true
                )

                Spacer(minLength: 4)

                if let goalSeconds = target.goalDurationSeconds {
                    Text(DurationFormatter.hms(goalSeconds))
                        .font(.system(size: 13, weight: .black, design: .rounded).monospacedDigit())
                        .foregroundStyle(WatchTheme.voltGold)
                        .lineLimit(1)
                }
            }

            Text(target.eventName)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .watchCard(cornerRadius: 16, glowColor: WatchTheme.voltGold)
        .padding(.top, 2)
    }

    private func sectionHeader(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(WatchTheme.voltGold)
            Spacer()
        }
        .padding(.horizontal, 4)
        .padding(.top, 6)
    }

    private func presetCard(_ template: WorkoutTemplate) -> some View {
        let badge = WatchTheme.divisionBadge(for: template.division)
        let stationCount = template.segments.filter { $0.type == .station }.count
        let estGoal = Int(template.estimatedDurationSeconds.rounded())

        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    if let badge {
                        WatchFrostedPill(text: badge.label, tint: badge.tint, fontSize: 8, horizontalPadding: 6, verticalPadding: 2)
                    } else if !template.isBuiltIn {
                        WatchFrostedPill(text: "CUSTOM", tint: WatchTheme.runCyan, fontSize: 8, horizontalPadding: 6, verticalPadding: 2)
                    }

                    Text("\(stationCount) stations")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(WatchTheme.textSecondary)
                        .lineLimit(1)
                }

                Text(template.isBuiltIn ? (template.division?.shortName ?? template.name) : template.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Text("GOAL \(WatchTheme.compactDuration(TimeInterval(estGoal)))")
                    .font(.system(size: 10, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(WatchTheme.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.white.opacity(0.32))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .watchCard(cornerRadius: 16)
    }

    private var historyCard: some View {
        HStack(spacing: 8) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(WatchTheme.voltGold)

            Text(HyroxSimWatchStrings.Localizable.Nav.history)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.white.opacity(0.32))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .watchCard(cornerRadius: 16)
    }
}
