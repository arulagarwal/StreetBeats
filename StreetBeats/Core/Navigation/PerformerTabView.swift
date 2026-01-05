//
//  PerformerTabView.swift
//  StreetBeats
//
//  Tab navigation for performers
//

import SwiftUI

struct PerformerTabView: View {
    @EnvironmentObject var coordinator: NavigationCoordinator
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        TabView(selection: $coordinator.selectedTab) {
            // Home Tab
            NavigationStack {
                PerformerHomeView()
                    .navigationBarHidden(true)
            }
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }
            .tag(0)
            
            // Go Live Tab
            NavigationStack {
                GoLiveView()
            }
            .tabItem {
                Label("Go Live", systemImage: "music.mic")
            }
            .tag(1)
            
            // Stats Tab
            NavigationStack {
                PerformanceStatsView()
            }
            .tabItem {
                Label("Stats", systemImage: "chart.bar.fill")
            }
            .tag(2)
            
            // Profile Tab
            NavigationStack {
                PerformerProfileView()
                    .navigationBarHidden(true)
            }
            .tabItem {
                Label("Profile", systemImage: "person.fill")
            }
            .tag(3)
        }
        .accentColor(.blue)
    }
}