//
//  StreetBeatsApp.swift
//  StreetBeats
//
//  Created by Arul Agarwal on 11/12/25.
//

import SwiftUI
import FirebaseCore
// import Stripe // Uncomment when Stripe key is added

@main
struct StreetBeatsApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var themeManager = ThemeManager.shared
    
    init() {
        // Stripe initialization
        // StripeAPI.defaultPublishableKey = Config.Keys.stripePublishableKey
    }
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(themeManager)
                .preferredColorScheme(themeManager.isDarkMode ? .dark : .light)
        }
    }
}

// MARK: - Root View
struct RootView: View {
    @StateObject private var coordinator = NavigationCoordinator.shared
    @StateObject private var appState = AppState.shared
    
    var body: some View {
        RootNavigationView()
            .environmentObject(coordinator)
            .environmentObject(appState)
    }
}
