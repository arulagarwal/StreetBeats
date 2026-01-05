//
//  NavigationRoute.swift
//  StreetBeats
//
//  Define all navigation routes in the app
//

import Foundation

enum NavigationRoute: Hashable {
    // Authentication Flow
    case login
    case signUp
    case forgotPassword
    case roleSelection
    
    // Onboarding Flow
    case musicianSetup
    case listenerSetup
    case onboardingComplete
    
    // Performer Routes
    case performerHome
    case goLive
    case activePerformance(performanceId: String)
    case performanceStats
    case performerProfile(performerId: String?)
    case earnings
    case performanceHistory
    
    // Listener Routes
    case listenerHome
    case mapView
    case artistProfile(performerId: String)
    case sendTip(performerId: String, performanceId: String?)
    case following
    case listenerProfile
    case transactionHistory
    
    // Shared Routes
    case settings
    case editProfile
    case notifications
    case help
    case about
    
    // Deep Link Support
    case deepLink(url: URL)
}