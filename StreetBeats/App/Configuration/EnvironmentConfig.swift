//
//  EnvironmentConfig.swift
//  StreetBeats
//
//  Runtime environment configuration
//  Supports Staging and Production modes only
//

import Foundation
import SwiftUI
import Combine

// MARK: - Environment Configuration Manager
@MainActor
class EnvironmentConfig: ObservableObject {
    static let shared = EnvironmentConfig()
    
    // MARK: - Published Properties
    @Published private(set) var currentMode: AppMode
    
    // MARK: - Configuration Keys
    private enum Keys {
        static let appMode = "app_mode"
    }
    
    // MARK: - App Mode (Staging or Production only)
    enum AppMode: String, CaseIterable {
        case staging = "staging"
        case production = "production"
        
        var displayName: String {
            switch self {
            case .staging: return "Staging"
            case .production: return "Production"
            }
        }
        
        var color: Color {
            switch self {
            case .staging: return .orange
            case .production: return .green
            }
        }
        
        var apiBaseURL: String {
            switch self {
            case .staging:
                return "https://staging-api.streetbeats.com"
            case .production:
                return "https://api.streetbeats.com"
            }
        }
        
        var stripePublishableKey: String {
            switch self {
            case .staging:
                return "pk_test_YOUR_TEST_KEY"
            case .production:
                return "pk_live_YOUR_LIVE_KEY"
            }
        }
    }
    
    // MARK: - Computed Properties
    
    var isStaging: Bool {
        currentMode == .staging
    }
    
    var isProduction: Bool {
        currentMode == .production
    }
    
    // MARK: - Initialization
    private init() {
        // Load saved mode or default to staging for DEBUG builds
        if let savedMode = UserDefaults.standard.string(forKey: Keys.appMode),
           let mode = AppMode(rawValue: savedMode) {
            self.currentMode = mode
        } else {
            #if DEBUG
            self.currentMode = .staging
            #else
            self.currentMode = .production
            #endif
        }
    }
    
    // MARK: - Public Methods
    
    func switchMode(to mode: AppMode) {
        currentMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: Keys.appMode)
        print("[EnvironmentConfig] Switched to \(mode.displayName) mode")
    }
}
