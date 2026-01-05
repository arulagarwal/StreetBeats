//
//  ThemeManager.swift
//  StreetBeats
//
//  Design System - Theme Management
//

import SwiftUI
import Combine

// MARK: - Theme Manager
public class ThemeManager: ObservableObject {
    public static let shared = ThemeManager()
    
    @Published public var currentTheme: Theme = LightTheme()
    @Published public var isDarkMode: Bool = false {
        didSet {
            currentTheme = isDarkMode ? DarkTheme() : LightTheme()
        }
    }
    
    private init() {
        // Check system appearance
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            isDarkMode = windowScene.traitCollection.userInterfaceStyle == .dark
        }
    }
}

// MARK: - Theme Environment Key
struct ThemeEnvironmentKey: EnvironmentKey {
    static let defaultValue: Theme = LightTheme()
}

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeEnvironmentKey.self] }
        set { self[ThemeEnvironmentKey.self] = newValue }
    }
}

// MARK: - View Extension for Theming
extension View {
    func themed() -> some View {
        self.environmentObject(ThemeManager.shared)
            .environment(\.theme, ThemeManager.shared.currentTheme)
    }
}
