//
//  AppEnvironment.swift
//  StreetBeats
//
//  Application environment configuration
//  Supports Staging and Production only
//

import Foundation

enum AppEnvironment {
    case staging
    case production
    
    static let current: AppEnvironment = {
        #if DEBUG
        return .staging
        #else
        return .production
        #endif
    }()
    
    static var isDebug: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
    
    static var isTestFlight: Bool {
        guard let receiptURL = Bundle.main.appStoreReceiptURL else {
            return false
        }
        return receiptURL.lastPathComponent == "sandboxReceipt"
    }
    
    static var isProduction: Bool {
        return current == .production && !isTestFlight
    }
    
    static var isStaging: Bool {
        return current == .staging
    }
    
    static var displayName: String {
        switch current {
        case .staging:
            return "Staging"
        case .production:
            return isTestFlight ? "TestFlight" : "Production"
        }
    }
    
    // MARK: - Logging
    static var shouldEnableVerboseLogging: Bool {
        return isDebug || current == .staging
    }
    
    // MARK: - Analytics
    static var shouldEnableAnalytics: Bool {
        return current == .production && !isDebug
    }
    
    // MARK: - Crash Reporting
    static var shouldEnableCrashReporting: Bool {
        return current == .production || current == .staging
    }
}
