//
//  RootNavigationView.swift
//  StreetBeats
//
//  Root navigation view that manages app-wide navigation
//

import SwiftUI

struct RootNavigationView: View {
    @StateObject private var coordinator = NavigationCoordinator.shared
    @StateObject private var appState = AppState.shared
    @EnvironmentObject var themeManager: ThemeManager
    
    var body: some View {
        ZStack {
            // Main Navigation Content
            Group {
                switch coordinator.currentFlow {
                case .authentication:
                    AuthenticationFlowView()
                        .environmentObject(coordinator)
                        .environmentObject(appState)
                    
                case .onboarding:
                    OnboardingFlowView()
                        .environmentObject(coordinator)
                        .environmentObject(appState)
                    
                case .main:
                    MainAppView()
                        .environmentObject(coordinator)
                        .environmentObject(appState)
                }
            }
            .animation(.easeInOut, value: coordinator.currentFlow)
            
            // Global Error/Success Messages
            VStack {
                Spacer()
                
                if let error = appState.error {
                    ErrorToastView(error: error)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .onTapGesture {
                            appState.clearMessages()
                        }
                }
                
                if let success = appState.successMessage {
                    SuccessToastView(message: success)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .onTapGesture {
                            appState.clearMessages()
                        }
                }
            }
            .animation(.spring(), value: appState.error)
            .animation(.spring(), value: appState.successMessage)
        }
    }
}
