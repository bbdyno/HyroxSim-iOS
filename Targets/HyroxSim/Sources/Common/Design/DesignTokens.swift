//
//  DesignTokens.swift
//  HyroxSim
//
//  Created by bbdyno on 4/7/26.
//

import UIKit

/// App-wide design tokens.
/// Color scheme: APEX CARBON dark athletic aesthetic.
public enum DesignTokens {

    public enum Color {
        // MARK: - Base
        public static let background = UIColor(red: 0.035, green: 0.039, blue: 0.059, alpha: 1) // #090A0F
        public static let surface = UIColor(red: 0.075, green: 0.086, blue: 0.125, alpha: 1)    // #131620
        public static let surfaceElevated = UIColor(red: 0.110, green: 0.125, blue: 0.176, alpha: 1) // #1C202D

        // MARK: - Accent
        public static var accent: UIColor { AppThemeManager.shared.current.accentColor }
        public static var accentDim: UIColor { AppThemeManager.shared.current.accentDimColor }

        // MARK: - Text
        public static let textPrimary = UIColor.white
        public static let textSecondary = UIColor(red: 0.62, green: 0.65, blue: 0.72, alpha: 1)
        public static let textTertiary = UIColor(red: 0.40, green: 0.43, blue: 0.50, alpha: 1)

        // MARK: - Segment type indicators (subtle, for breakdown dots)
        public static let runAccent = UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1)     // #38BDF8
        public static let roxZoneAccent = UIColor(red: 0.98, green: 0.57, blue: 0.24, alpha: 1) // #FB923C
        public static var stationAccent: UIColor { accent }

        // MARK: - Active workout backgrounds (darker versions for full-screen)
        public static let runBackground = UIColor(red: 0.05, green: 0.15, blue: 0.3, alpha: 1)
        public static let roxZoneBackground = UIColor(red: 0.25, green: 0.15, blue: 0.0, alpha: 1)
        public static let stationBackground = UIColor(red: 0.15, green: 0.12, blue: 0.0, alpha: 1)

        // MARK: - Functional
        public static let destructive = UIColor.systemRed
        public static let success = UIColor(red: 0.20, green: 0.83, blue: 0.60, alpha: 1)       // #34D399

        public static let overGoal = UIColor(red: 0.98, green: 0.45, blue: 0.22, alpha: 1)

        // MARK: - Card
        public static let cardBackground = surface

        // MARK: - Course map
        public static let track = UIColor(red: 0.14, green: 0.16, blue: 0.21, alpha: 1)
        public static let hairline = UIColor(white: 1.0, alpha: 0.055)

        // MARK: - APEX CARBON
        public static let surfaceDeep = UIColor(red: 0.055, green: 0.063, blue: 0.090, alpha: 1) // #0E1017
        public static let surfaceHighlight = UIColor(red: 0.153, green: 0.173, blue: 0.235, alpha: 1) // #272C3C
        public static let borderSubtle = UIColor(white: 1.0, alpha: 0.065)
        public static let borderStrong = UIColor(white: 1.0, alpha: 0.12)
        public static var accentGlow: UIColor { AppThemeManager.shared.current.accentGlowColor }
        public static var accentBorder: UIColor { AppThemeManager.shared.current.accentBorderColor }
        public static let inArchAccent = UIColor(red: 0.22, green: 0.85, blue: 0.98, alpha: 1)
        public static let outArchAccent = UIColor(red: 0.98, green: 0.57, blue: 0.24, alpha: 1)
        public static var finishArchAccent: UIColor { accent }
    }

    public enum Spacing {
        public static let xs: CGFloat = 4
        public static let s: CGFloat = 8
        public static let m: CGFloat = 16
        public static let l: CGFloat = 24
        public static let xl: CGFloat = 32
    }

    public enum Radius {
        public static let card: CGFloat = 22
        public static let control: CGFloat = 16
        public static let badge: CGFloat = 10
        public static let tactical: CGFloat = 14
        public static let pill: CGFloat = 999
    }

    public enum Font {
        public static let largeNumber = UIFont.monospacedDigitSystemFont(ofSize: 48, weight: .bold)
        public static let mediumNumber = UIFont.monospacedDigitSystemFont(ofSize: 28, weight: .semibold)
        public static let smallNumber = UIFont.monospacedDigitSystemFont(ofSize: 17, weight: .medium)
        public static let label = UIFont.systemFont(ofSize: 11, weight: .bold)
        public static let headline = UIFont.systemFont(ofSize: 18, weight: .bold)
        public static let title = UIFont.systemFont(ofSize: 34, weight: .black)

        /// Expanded-width system font for headings and tracked captions.
        public static func wide(_ size: CGFloat, weight: UIFont.Weight = .bold) -> UIFont {
            .systemFont(ofSize: size, weight: weight, width: .expanded)
        }

        /// 운동 중 화면의 주인공 숫자: 기울어진 가장 굵은 숫자.
        public static func bigNumber(_ size: CGFloat) -> UIFont {
            let base = UIFont.monospacedDigitSystemFont(ofSize: size, weight: .black)
            guard let descriptor = base.fontDescriptor.withSymbolicTraits([.traitItalic, .traitBold]) else { return base }
            return UIFont(descriptor: descriptor, size: size)
        }

        public static func number(_ size: CGFloat, weight: UIFont.Weight = .heavy) -> UIFont {
            .monospacedDigitSystemFont(ofSize: size, weight: weight)
        }
    }
}
