//
//  WorkoutDisplayView.swift
//  HyroxSimWatch
//
//  Created by bbdyno on 4/18/26.
//

import SwiftUI
import WatchKit
import HyroxCore

/// 워치 자체 운동(ActiveWorkoutView) 과 폰 미러(PhoneMirrorWorkoutView) 가 공유하는
/// 실시간 메트릭 레이아웃. 데이터/명령은 WorkoutDisplaying 프로토콜로 추상화된다.
struct WorkoutDisplayView<Model: WorkoutDisplaying & AnyObject>: View {
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let model: Model

    var body: some View {
        GeometryReader { proxy in
            workoutContent(in: proxy)
        }
    }

    @ViewBuilder
    private func workoutContent(in proxy: GeometryProxy) -> some View {
        if isLuminanceReduced {
            metricsPage(in: proxy)
        } else {
            TabView {
                metricsPage(in: proxy)

                // 대회용 랩 카운터 — 워치 자체 운동에서만 붙는다(폰 미러는 폰이 센다).
                if model.supportsLapCounter {
                    RaceLapPage(model: model, accentColor: accentColor)
                }

                WorkoutActionPage(
                    isPaused: model.isPaused,
                    isLastSegment: model.isLastSegment,
                    accentColor: accentColor,
                    onTogglePause: {
                        WKInterfaceDevice.current().play(.click)
                        model.togglePause()
                    },
                    onAdvance: {
                        WKInterfaceDevice.current().play(model.isLastSegment ? .success : .directionUp)
                        model.advance()
                    },
                    onEnd: {
                        WKInterfaceDevice.current().play(.stop)
                        model.endWorkout()
                    }
                )
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .background(WatchTheme.backgroundOLED.ignoresSafeArea())
        }
    }

    @ViewBuilder
    private func metricsPage(in proxy: GeometryProxy) -> some View {
        let horizontalPadding: CGFloat = proxy.size.width < 190 ? 10 : 12
        let topPadding: CGFloat = 2
        let isCompact = proxy.size.height < 195
        let timerSize: CGFloat = isLuminanceReduced ? 44 : (isCompact ? 46 : 54)
        let controlHeight: CGFloat = isCompact ? 32 : 34

        VStack(spacing: 0) {
            if !model.stripCells.isEmpty {
                WatchSegmentStrip(
                    cells: model.stripCells,
                    currentAccent: accentColor,
                    dimmed: isLuminanceReduced
                )
                .frame(height: 6)
                .padding(.bottom, 5)
            }

            phaseHeaderRow

            Spacer(minLength: 2)

            Text(model.segmentElapsedText)
                .font(WatchTheme.heroTimerFont(size: timerSize))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .frame(maxWidth: .infinity)

            deltaOrTargetBadge
                .padding(.top, 2)

            if !isLuminanceReduced {
                HStack(spacing: 6) {
                    HStack(spacing: 3) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 9.5, weight: .bold))
                        Text(model.heartRateText)
                            .font(WatchTheme.metricFont(size: isCompact ? 14 : 15, weight: .semibold))
                    }
                    .foregroundStyle(model.heartRateText == "—" ? .white.opacity(0.45) : displayHeartColor)
                    .lineLimit(1)

                    Text("·")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(WatchTheme.textTertiary)

                    Text(model.totalElapsedText)
                        .font(WatchTheme.metricFont(size: isCompact ? 14 : 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.82))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .padding(.top, 4)
            }

            Spacer(minLength: 2)

            if !isLuminanceReduced {
                bottomControlBar(height: controlHeight)
            }
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.top, topPadding)
        .padding(.bottom, isLuminanceReduced ? 10 : 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(WatchTheme.backgroundOLED.ignoresSafeArea())
    }

    @ViewBuilder
    private func bottomControlBar(height: CGFloat) -> some View {
        let advanceTint = model.isLastSegment ? WatchTheme.emerald : accentColor
        HStack(spacing: 6) {
            Button {
                WKInterfaceDevice.current().play(.click)
                model.togglePause()
            } label: {
                Image(systemName: model.isPaused ? "play.fill" : "pause.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(model.isPaused ? WatchTheme.coralAmber : .white)
                    .frame(width: height + 10, height: height)
                    .background(
                        Capsule().fill(model.isPaused ? WatchTheme.coralAmber.opacity(0.18) : WatchTheme.surfaceElevated)
                    )
                    .overlay {
                        Capsule().strokeBorder(
                            model.isPaused ? WatchTheme.coralAmber.opacity(0.45) : WatchTheme.rimSubtle,
                            lineWidth: 0.5
                        )
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(model.isPaused ? "Resume" : "Pause")

            Button {
                WKInterfaceDevice.current().play(model.isLastSegment ? .success : .directionUp)
                model.advance()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: model.isLastSegment ? "checkmark" : "arrow.forward")
                        .font(.system(size: 12, weight: .bold))
                    Text(model.isLastSegment ? "FINISH" : "NEXT")
                        .font(.system(size: 12, weight: .bold))
                        .tracking(0.3)
                        .lineLimit(1)
                }
                .foregroundStyle(advanceTint)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(Capsule().fill(advanceTint.opacity(0.16)))
                .overlay {
                    Capsule().strokeBorder(advanceTint.opacity(0.40), lineWidth: 0.5)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(model.isLastSegment ? "Finish workout" : "Next segment")
        }
    }

    @ViewBuilder
    private var phaseHeaderRow: some View {
        HStack(spacing: 5) {
            if !model.isConnected {
                WatchFrostedPill(
                    text: "PHONE DISCONNECTED",
                    tint: WatchTheme.destructiveSoft,
                    fontSize: 9,
                    horizontalPadding: 7,
                    verticalPadding: 3
                )
            } else {
                WatchFrostedPill(
                    text: phasePillText,
                    tint: displayAccentColor,
                    fontSize: 10,
                    horizontalPadding: 8,
                    verticalPadding: 3,
                    glow: !isLuminanceReduced
                )

                if model.accent == .run,
                   model.supportsLapCounter,
                   model.isLapCounterAvailable,
                   model.lapCount > 0,
                   !isLuminanceReduced {
                    WatchFrostedPill(
                        text: "LAP \(model.lapCount)",
                        tint: .white.opacity(0.88),
                        fontSize: 9,
                        horizontalPadding: 6,
                        verticalPadding: 2.5
                    )
                } else if model.accent == .station,
                          model.goalText != "—",
                          let target = model.stationTargetText,
                          !isLuminanceReduced {
                    WatchFrostedPill(
                        text: target,
                        tint: .white.opacity(0.85),
                        fontSize: 9,
                        horizontalPadding: 6,
                        verticalPadding: 2.5
                    )
                } else if model.accent == .roxZone,
                          let nextTitle = model.nextDisplayTitle,
                          !isLuminanceReduced {
                    Text("→ \(nextTitle)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(WatchTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }

            Spacer(minLength: 0)

            if model.isPaused && !isLuminanceReduced {
                WatchFrostedPill(
                    text: "PAUSED",
                    tint: WatchTheme.coralAmber,
                    fontSize: 8,
                    horizontalPadding: 6,
                    verticalPadding: 2
                )
            }
        }
    }

    @ViewBuilder
    private var deltaOrTargetBadge: some View {
        if model.goalText != "—" {
            let deltaColor = isLuminanceReduced ? Color.white.opacity(0.85) : goalDeltaColor
            Text(model.goalDeltaText)
                .font(WatchTheme.metricFont(size: isLuminanceReduced ? 16 : 18, weight: .semibold))
                .foregroundStyle(deltaColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 11)
                .padding(.vertical, 2.5)
                .background(Capsule().fill(deltaColor.opacity(isLuminanceReduced ? 0.08 : 0.16)))
                .overlay {
                    Capsule().strokeBorder(deltaColor.opacity(isLuminanceReduced ? 0.2 : 0.42), lineWidth: 0.5)
                }
                .shadow(color: isLuminanceReduced ? .clear : deltaColor.opacity(0.28), radius: 4)
        } else if !isLuminanceReduced, model.accent == .station, let target = model.stationTargetText {
            // 목표 시간이 없는 스테이션은 수행량이라도 보여 준다.
            WatchFrostedPill(
                text: target,
                tint: .white.opacity(0.88),
                fontSize: 12,
                horizontalPadding: 10,
                verticalPadding: 3
            )
        }
    }

    private var phasePillText: String {
        switch model.accent {
        case .run:
            let compact = model.segmentLabel
                .replacingOccurrences(of: " / ", with: "/")
                .uppercased()
            return compact.isEmpty ? model.currentDisplayTitle.uppercased() : compact

        case .roxZone:
            return "ROXZONE"

        case .station:
            let name = model.currentDisplayTitle.uppercased()
            if let number = parsedStationNumber(from: model.segmentLabel) {
                return "\(number) \(name)"
            }
            return name
        }
    }

    private func parsedStationNumber(from label: String) -> String? {
        // Parses "STATION 2 / 8" -> "02"
        let upper = label.uppercased()
        guard upper.hasPrefix("STATION") else { return nil }
        let digits = upper
            .replacingOccurrences(of: "STATION", with: "")
            .trimmingCharacters(in: .whitespaces)
            .split(separator: "/")
            .first?
            .trimmingCharacters(in: .whitespaces)
        guard let digits, let value = Int(digits) else { return nil }
        return String(format: "%02d", value)
    }

    private var accentColor: Color {
        WatchTheme.phaseColor(for: model.accent)
    }

    private var displayAccentColor: Color {
        isLuminanceReduced ? .white : accentColor
    }

    private var heartColor: Color {
        switch model.heartRateZone {
        case .z1: return WatchTheme.textSecondary
        case .z2: return WatchTheme.runCyan
        case .z3: return WatchTheme.emerald
        case .z4: return WatchTheme.coralAmber
        case .z5: return WatchTheme.destructiveSoft
        case .none: return .white
        }
    }

    private var displayHeartColor: Color {
        isLuminanceReduced ? .white : heartColor
    }

    private var goalDeltaColor: Color {
        if model.goalText == "—" { return .white.opacity(0.8) }
        return WatchTheme.deltaColor(isOverGoal: model.isOverGoal)
    }
}

// MARK: - 구간 띠

enum WatchPalette {
    static let accent = WatchTheme.voltGold
    static let overGoal = WatchTheme.coralAmber
}

/// 레이스 전체를 한 줄로. 끝난 칸은 목표 대비 색(에메랄드/코랄), 지금 칸은 위상 컬러 발광.
struct WatchSegmentStrip: View {
    let cells: [SegmentStripState]
    var currentAccent: Color = .white
    var dimmed = false

    var body: some View {
        GeometryReader { proxy in
            let gap: CGFloat = 2
            let count = CGFloat(max(cells.count, 1))
            let width = max((proxy.size.width - gap * (count - 1)) / count, 2)
            HStack(spacing: gap) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, cell in
                    let isCurrent = cell == .current
                    Capsule()
                        .fill(color(for: cell))
                        .frame(width: width, height: isCurrent ? 6 : 4)
                        .shadow(
                            color: (isCurrent && !dimmed) ? currentAccent.opacity(0.75) : .clear,
                            radius: isCurrent ? 3 : 0
                        )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .accessibilityHidden(true)
    }

    private func color(for cell: SegmentStripState) -> Color {
        switch cell {
        case .ahead: return dimmed ? .white.opacity(0.65) : WatchTheme.emerald
        case .behind: return dimmed ? .white.opacity(0.45) : WatchTheme.coralAmber
        case .neutral: return .white.opacity(0.45)
        case .current: return dimmed ? .white : currentAccent
        case .upcoming: return .white.opacity(0.15)
        }
    }
}
