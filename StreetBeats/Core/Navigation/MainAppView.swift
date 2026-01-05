//
//  MainAppView.swift
//  StreetBeats
//
//  Main app view with role-based tab navigation
//

import SwiftUI

struct MainAppView: View {
    @EnvironmentObject var coordinator: NavigationCoordinator
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        Group {
            if appState.currentUser?.role == .musician {
                PerformerTabView()
            } else {
                ListenerTabView()
            }
        }
        .sheet(item: $coordinator.activeModal) { modal in
            modalView(for: modal)
        }
    }
    
    @ViewBuilder
    private func modalView(for modal: ModalType) -> some View {
        switch modal {
        case .goLive:
            GoLiveModalView()
                .environmentObject(coordinator)
                .environmentObject(appState)
            
        case .sendTip(let performerId):
            SendTipModalView(performerId: performerId)
                .environmentObject(coordinator)
                .environmentObject(appState)
            
        case .filter:
            FilterModalView()
                .environmentObject(coordinator)
                .environmentObject(appState)
            
        case .performanceDetails(let performanceId):
            PerformanceDetailsModalView(performanceId: performanceId)
                .environmentObject(coordinator)
                .environmentObject(appState)
            
        case .settings:
            SettingsModalView()
                .environmentObject(coordinator)
                .environmentObject(appState)
        }
    }
}