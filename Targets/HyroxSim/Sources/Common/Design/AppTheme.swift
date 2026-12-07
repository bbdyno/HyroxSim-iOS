//
//  AppTheme.swift
//  HyroxSim
//
//  Created by bbdyno on 12/7/26.
//

import UIKit

extension Notification.Name {
    /// Posted whenever the user selects a different accent color theme.
    public static let hyroxThemeDidChange = Notification.Name("com.hyroxsim.themeDidChange")
}

/// Pro accent color themes available across the APEX CARBON interface.
public enum AppTheme: String, CaseIterable, Sendable {
    case apexVolt
    case kintexCyan
    case podiumEmerald
    case nitroFlame

    public var displayName: String {
        switch self {
        case .apexVolt: return "APEX VOLT"
        case .kintexCyan: return "KINTEX CYAN"
        case .podiumEmerald: return "PODIUM EMERALD"
        case .nitroFlame: return "NITRO FLAME"
        }
    }

    public var localizedSubtitle: String {
        switch self {
        case .apexVolt: return "볼트 골드"
        case .kintexCyan: return "아레나 시안"
        case .podiumEmerald: return "포디움 에메랄드"
        case .nitroFlame: return "나이트로 플레임"
        }
    }

    public var hexString: String {
        switch self {
        case .apexVolt: return "#FFE01B"
        case .kintexCyan: return "#38BDF8"
        case .podiumEmerald: return "#34D399"
        case .nitroFlame: return "#FF6B2C"
        }
    }

    public var accentColor: UIColor {
        switch self {
        case .apexVolt:
            return UIColor(red: 1.0, green: 0.878, blue: 0.106, alpha: 1)      // #FFE01B
        case .kintexCyan:
            return UIColor(red: 0.220, green: 0.741, blue: 0.973, alpha: 1)    // #38BDF8
        case .podiumEmerald:
            return UIColor(red: 0.204, green: 0.827, blue: 0.600, alpha: 1)    // #34D399
        case .nitroFlame:
            return UIColor(red: 1.0, green: 0.420, blue: 0.173, alpha: 1)      // #FF6B2C
        }
    }

    public var accentDimColor: UIColor {
        accentColor.withAlphaComponent(0.24)
    }

    public var accentGlowColor: UIColor {
        accentColor.withAlphaComponent(0.12)
    }

    public var accentBorderColor: UIColor {
        accentColor.withAlphaComponent(0.32)
    }
}

/// Persists and broadcasts the user's selected `AppTheme`.
public final class AppThemeManager: @unchecked Sendable {

    public static let shared = AppThemeManager()

    public static let storageKey = "hyrox.selectedAppTheme"

    private let lock = NSLock()
    private let defaults: UserDefaults
    private var cachedTheme: AppTheme

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let raw = defaults.string(forKey: Self.storageKey),
           let stored = AppTheme(rawValue: raw) {
            self.cachedTheme = stored
        } else {
            self.cachedTheme = .apexVolt
        }
    }

    public var current: AppTheme {
        get {
            lock.lock()
            defer { lock.unlock() }
            if let raw = defaults.string(forKey: Self.storageKey),
               let stored = AppTheme(rawValue: raw) {
                cachedTheme = stored
                return stored
            }
            return cachedTheme
        }
        set {
            lock.lock()
            let changed = cachedTheme != newValue
            cachedTheme = newValue
            defaults.set(newValue.rawValue, forKey: Self.storageKey)
            lock.unlock()

            if changed || defaults.string(forKey: Self.storageKey) == newValue.rawValue {
                NotificationCenter.default.post(
                    name: .hyroxThemeDidChange,
                    object: self,
                    userInfo: ["theme": newValue.rawValue]
                )
            }
        }
    }
}
