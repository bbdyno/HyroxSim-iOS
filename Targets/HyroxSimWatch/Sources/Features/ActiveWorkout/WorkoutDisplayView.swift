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
        let topPadding: CGFloat = 4
        let isCompact = proxy.size.height < 190
        let timerSize: CGFloat = isLuminanceReduced ? 44 : (isCompact ? 48 : 54)
        let edgeClearance = max(proxy.size.width * 0.08, 14)
        let knobSize: CGFloat = 44
        // 넘김 손잡이는 왼쪽 아래 구석에 있다. 심박·총 시간은 그 오른쪽 같은 높이에 둔다 —
        // 손잡이 위로 한 줄을 통째로 비우면 타이머가 작아진다.
        let bottomContentInset: CGFloat = isLuminanceReduced ? 14 : edgeClearance + (knobSize - 20) / 2
        let knobColumn: CGFloat = edgeClearance + knobSize + 6 - horizontalPadding

        VStack(spacing: 0) {
            if !model.stripCells.isEmpty {
                WatchSegmentStrip(
                    cells: model.stripCells,
                    currentAccent: accentColor,
                    dimmed: isLuminanceReduced
                )
                .frame(height: 6)
                .padding(.bottom, 6)
            }

            phaseHeaderRow

            Spacer(minLength: 0)

            Text(model.segmentElapsedText)
                .font(.system(size: timerSize, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .frame(maxWidth: .infinity)

            deltaOrTargetBadge
                .padding(.top, 2)

            Spacer(minLength: 0)

            if !isLuminanceReduced {
                HStack(alignment: .lastTextBaseline) {
                    HStack(spacing: 4) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text(model.heartRateText)
                            .font(.system(size: 16, weight: .heavy, design: .rounded).monospacedDigit())
                    }
                    .foregroundStyle(model.heartRateText == "—" ? .white.opacity(0.45) : displayHeartColor)
                    .lineLimit(1)

                    Spacer(minLength: 4)

                    Text(model.totalElapsedText)
                        .font(.system(size: 16, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.78))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(.leading, knobColumn)
            }
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.top, topPadding)
        .padding(.bottom, bottomContentInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(WatchTheme.backgroundOLED.ignoresSafeArea())
        .overlay {
            if !isLuminanceReduced {
                WorkoutControlBar(
                    isLastSegment: model.isLastSegment,
                    accentColor: accentColor,
                    edgeClearance: edgeClearance,
                    knobSize: knobSize,
                    onAdvance: {
                        WKInterfaceDevice.current().play(model.isLastSegment ? .success : .directionUp)
                        model.advance()
                    }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(nil, value: model.accent)
                .animation(nil, value: model.isOverGoal)
            }
        }
    }

    @ViewBuilder
    private var phaseHeaderRow: some View {
        HStack(spacing: 6) {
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

                if model.accent == .roxZone,
                   let nextTitle = model.nextDisplayTitle,
                   !isLuminanceReduced {
                    Text("→ \(nextTitle)")
                        .font(.system(size: 10, weight: .bold))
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
                .font(.system(size: isLuminanceReduced ? 17 : 20, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(deltaColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 12)
                .padding(.vertical, 3)
                .background(Capsule().fill(deltaColor.opacity(isLuminanceReduced ? 0.08 : 0.16)))
                .overlay {
                    Capsule().strokeBorder(deltaColor.opacity(isLuminanceReduced ? 0.2 : 0.42), lineWidth: 0.5)
                }
                .shadow(color: isLuminanceReduced ? .clear : deltaColor.opacity(0.32), radius: 5)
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
