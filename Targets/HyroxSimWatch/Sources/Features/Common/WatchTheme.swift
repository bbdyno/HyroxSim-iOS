//
//  WatchTheme.swift
//  HyroxSimWatch
//
//  Created by bbdyno on 12/7/26.
//

import SwiftUI
import HyroxCore

/// APEX CARBON design tokens & lightweight primitives for Apple Watch.
enum WatchTheme {
    // MARK: - Surfaces (OLED Obsidian)
    static let backgroundOLED = Color.black
    static let backgroundObsidian = Color(red: 0.035, green: 0.039, blue: 0.059) // #090A0F
    static let surface = Color(red: 0.078, green: 0.094, blue: 0.141)            // #141824
    static let surfaceElevated = Color(red: 0.110, green: 0.125, blue: 0.176)    // #1C202D
    static let rimSubtle = Color.white.opacity(0.08)

    // MARK: - Semantic Phase Palette (matches iPhone 2.1)
    static let voltGold = Color(red: 1.0, green: 0.878, blue: 0.106)             // #FFE01B
    static let runCyan = Color(red: 0.220, green: 0.741, blue: 0.973)            // #38BDF8
    static let roxCoral = Color(red: 0.984, green: 0.573, blue: 0.235)           // #FB923C
    static let stationGold = voltGold

    // MARK: - Delta & Functional
    static let emerald = Color(red: 0.204, green: 0.827, blue: 0.600)            // #34D399
    static let coralAmber = roxCoral                                             // #FB923C
    static let destructiveSoft = Color(red: 0.937, green: 0.267, blue: 0.267)    // #EF4444
    static let textSecondary = Color(red: 0.62, green: 0.65, blue: 0.72)
    static let textTertiary = Color(red: 0.44, green: 0.47, blue: 0.54)

    // MARK: - Typography

    static func heroTimerFont(size: CGFloat) -> Font {
        .system(size: size, weight: .bold).width(.condensed).monospacedDigit()
    }

    static func metricFont(size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }

    // MARK: - Helpers

    static func phaseColor(for accent: WorkoutDisplayAccent) -> Color {
        switch accent {
        case .run: return runCyan
        case .roxZone: return roxCoral
        case .station: return stationGold
        }
    }

    static func phaseColor(for segmentType: SegmentType) -> Color {
        switch segmentType {
        case .run: return runCyan
        case .roxZone: return roxCoral
        case .station: return stationGold
        }
    }

    static func deltaColor(isOverGoal: Bool) -> Color {
        isOverGoal ? coralAmber : emerald
    }

    static func deltaColor(for delta: TimeInterval) -> Color {
        if delta < 0 { return emerald }
        if delta > 0 { return coralAmber }
        return .white
    }

    static func divisionBadge(for division: HyroxDivision?) -> (label: String, tint: Color)? {
        guard let division else { return nil }
        switch division {
        case .menProSingle, .womenProSingle, .menProDouble, .womenProDouble:
            return ("PRO", voltGold)
        case .menOpenDouble, .womenOpenDouble, .mixedDouble:
            return ("DOUBLES", runCyan)
        case .menOpenSingle, .womenOpenSingle:
            return ("SINGLE", Color.white.opacity(0.85))
        }
    }

    /// Formats duration cleanly for wrist cards (`MM:SS` under 1h, `H:MM:SS` at/above 1h).
    static func compactDuration(_ seconds: TimeInterval) -> String {
        if seconds >= 3600 {
            return DurationFormatter.hms(seconds)
        }
        return DurationFormatter.ms(seconds)
    }
}

// MARK: - Reusable Wrist Primitives

struct WatchSquircleCardModifier: ViewModifier {
    let cornerRadius: CGFloat
    let fill: Color
    let rimColor: Color
    let glowColor: Color?

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(fill)
                    if let glowColor {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [glowColor.opacity(0.14), Color.clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(rimColor, lineWidth: 0.5)
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

extension View {
    func watchCard(
        cornerRadius: CGFloat = 16,
        fill: Color = WatchTheme.surface,
        rimColor: Color = WatchTheme.rimSubtle,
        glowColor: Color? = nil
    ) -> some View {
        modifier(WatchSquircleCardModifier(
            cornerRadius: cornerRadius,
            fill: fill,
            rimColor: rimColor,
            glowColor: glowColor
        ))
    }
}

struct WatchFrostedPill: View {
    let text: String
    let tint: Color
    var fontSize: CGFloat = 9
    var horizontalPadding: CGFloat = 7
    var verticalPadding: CGFloat = 3
    var glow: Bool = false

    var body: some View {
        Text(text)
            .font(.system(size: fontSize, weight: .bold))
            .tracking(0.3)
            .foregroundStyle(tint)
            .lineLimit(1)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background(Capsule().fill(tint.opacity(0.16)))
            .overlay {
                Capsule().strokeBorder(tint.opacity(0.34), lineWidth: 0.5)
            }
            .shadow(color: glow ? tint.opacity(0.32) : .clear, radius: glow ? 5 : 0)
    }
}
