//
//  ListenerTabView.swift
//  StreetBeats
//
//  Tab navigation for listeners
//

import SwiftUI

struct ListenerTabView: View {
    @EnvironmentObject var coordinator: NavigationCoordinator
    @EnvironmentObject var appState: AppState
    
    // Single shared ViewModel for all discovery-related views
    @StateObject private var discoveryViewModel = DiscoveryViewModel()
    
    var body: some View {
        TabView(selection: $coordinator.selectedTab) {
            // Home/Discover Tab
            NavigationStack {
                ListenerHomeView(viewModel: discoveryViewModel)
                    .navigationBarHidden(true)
            }
            .tabItem {
                Label("Discover", systemImage: "music.note.house.fill")
            }
            .tag(0)
            
            // Map Tab
            NavigationStack {
                MapView(viewModel: discoveryViewModel)
                    .navigationTitle("Map")
                    .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem {
                Label("Map", systemImage: "map.fill")
            }
            .tag(1)
            
            // Musicians Tab - Browse all musicians
            NavigationStack {
                DiscoveryView()
                    .navigationBarHidden(true)
            }
            .tabItem {
                Label("Musicians", systemImage: "music.mic")
            }
            .tag(2)
            
            // Profile Tab
            NavigationStack {
                ListenerProfileView()
                    .navigationBarHidden(true)
            }
            .tabItem {
                Label("Profile", systemImage: "person.fill")
            }
            .tag(3)
        }
        .accentColor(.blue)
        .task {
            // Load data once when tab view appears
            await discoveryViewModel.loadData()
        }
    }
}
