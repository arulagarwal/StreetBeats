//
//  OnboardingFlowView.swift
//  StreetBeats
//
//  Onboarding flow navigation
//

import SwiftUI
import CoreLocation

struct OnboardingFlowView: View {
    @EnvironmentObject var coordinator: NavigationCoordinator
    @EnvironmentObject var appState: AppState
    @State private var currentStep = 0
    
    var body: some View {
        VStack {
            // Progress indicator
            ProgressView(value: Double(currentStep + 1), total: 3)
                .padding()
            
            // Environment badge
            HStack {
                Spacer()
                if AppEnvironment.isStaging {
                    Text("STAGING")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange)
                        .cornerRadius(4)
                        .padding(.trailing)
                }
            }
            
            TabView(selection: $currentStep) {
                // Step 1: Welcome
                WelcomeOnboardingView()
                    .tag(0)
                
                // Step 2: Role-specific setup
                RoleSetupView()
                    .tag(1)
                
                // Step 3: Permissions
                PermissionsOnboardingView()
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut, value: currentStep)
            
            // Navigation buttons
            HStack {
                if currentStep > 0 {
                    Button(action: {
                        withAnimation {
                            currentStep -= 1
                        }
                    }) {
                        Text("Back")
                            .foregroundColor(.blue)
                    }
                    .contentShape(Rectangle())  // Make entire area tappable
                }
                
                Spacer()
                
                Button(action: {
                    if currentStep < 2 {
                        withAnimation {
                            currentStep += 1
                        }
                    } else {
                        coordinator.completeOnboarding()
                    }
                }) {
                    Text(currentStep < 2 ? "Next" : "Get Started")
                }
                .buttonStyle(.borderedProminent)
                .contentShape(Rectangle())  // Make entire area tappable
            }
            .padding()
        }
    }
}

// MARK: - Onboarding Step Views
struct WelcomeOnboardingView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 30) {
            Image(systemName: "music.note.house.fill")
                .font(.system(size: 80))
                .foregroundColor(.blue)
            
            Text("Welcome to StreetBeats")
                .font(.largeTitle)
                .bold()
            
            Text("Connect with street performers and support live music in your city")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            if appState.currentUser?.role == .musician {
                VStack(spacing: 15) {
                    FeatureRow(icon: "music.mic", 
                              title: "Go Live",
                              description: "Start performing and reach new audiences")
                    FeatureRow(icon: "dollarsign.circle", 
                              title: "Earn Tips",
                              description: "Receive instant payments from your fans")
                    FeatureRow(icon: "chart.line.uptrend.xyaxis", 
                              title: "Track Performance",
                              description: "Monitor your earnings and audience growth")
                }
                .padding(.top)
            } else {
                VStack(spacing: 15) {
                    FeatureRow(icon: "map", 
                              title: "Discover Performers",
                              description: "Find live music happening near you")
                    FeatureRow(icon: "heart", 
                              title: "Support Artists",
                              description: "Send tips to your favorite performers")
                    FeatureRow(icon: "person.2", 
                              title: "Follow Artists",
                              description: "Get notified when they go live")
                }
                .padding(.top)
            }
        }
        .padding()
    }
}
struct RoleSetupView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 30) {
            if appState.currentUser?.role == .musician {
                MusicianSetupOnboardingView()
            } else {
                ListenerSetupOnboardingView()
            }
        }
        .padding()
    }
}

struct MusicianSetupOnboardingView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "music.mic.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(.blue)
            
            Text("Set Up Your Profile")
                .font(.largeTitle)
                .bold()
            
            Text("Complete your performer profile to start earning")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
            
            // Profile setup fields would go here
            Text("Profile setup will be available in the Profile section")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding()
        }
    }
}

struct ListenerSetupOnboardingView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "music.note.list")
                .font(.system(size: 80))
                .foregroundColor(.blue)
            
            Text("Personalize Your Experience")
                .font(.largeTitle)
                .bold()
            
            Text("Tell us your music preferences")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
            
            // Genre selection would go here
            Text("You can update your preferences anytime in Settings")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding()
        }
    }
}

struct PermissionsOnboardingView: View {
    @State private var isRequestingLocation = false
    @State private var locationGranted = false
    @State private var skippedLocation = false
    
    var body: some View {
        VStack(spacing: 30) {
            Image(systemName: locationGranted ? "location.circle.fill" : "location.circle")
                .font(.system(size: 80))
                .foregroundColor(locationGranted ? .green : .blue)
            
            Text(locationGranted ? "Location Enabled" : "Enable Location")
                .font(.largeTitle)
                .bold()
            
            Text(locationGranted 
                 ? "You're all set! We can show you nearby performers."
                 : "We need your location to show nearby performers")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
            
            VStack(spacing: 20) {
                if !locationGranted && !skippedLocation {
                    Button(action: {
                        requestLocationPermission()
                    }) {
                        HStack {
                            if isRequestingLocation {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .tint(.white)
                            }
                            Text("Enable Location")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isRequestingLocation)
                    
                    Button("Maybe Later") {
                        skippedLocation = true
                        print("[PermissionsOnboardingView] User skipped location permission")
                    }
                    .foregroundColor(.secondary)
                } else if skippedLocation && !locationGranted {
                    // User skipped - show they can enable later
                    VStack(spacing: 12) {
                        Text("No problem!")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Text("You can enable location later in Settings.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Text("Tap 'Get Started' to continue")
                            .font(.subheadline)
                            .foregroundColor(.blue)
                            .padding(.top, 8)
                    }
                } else {
                    // Location already granted - show success state
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Location access granted")
                            .foregroundColor(.green)
                    }
                    .font(.headline)
                    
                    Text("Tap 'Get Started' to continue")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.top, 8)
                }
            }
            .padding(.top)
        }
        .padding()
        .onAppear {
            checkLocationStatus()
        }
    }
    
    private func checkLocationStatus() {
        let status = ServiceContainer.shared.locationService.authorizationStatus
        locationGranted = status == .authorizedWhenInUse || status == .authorizedAlways
    }
    
    private func requestLocationPermission() {
        isRequestingLocation = true
        
        let locationService = ServiceContainer.shared.locationService
        locationService.requestWhenInUseAuthorization()
        
        // Wait a moment for the permission dialog to complete
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            isRequestingLocation = false
            checkLocationStatus()
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
}