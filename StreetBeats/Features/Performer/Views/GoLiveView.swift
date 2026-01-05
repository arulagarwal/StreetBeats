//
//  GoLiveView.swift
//  StreetBeats
//
//  Screen for performers to start a live performance
//  Handles location permissions and displays current location
//

import SwiftUI
import CoreLocation

struct GoLiveView: View {
    @StateObject private var viewModel = PerformerViewModel()
    @State private var showActivePerformance = false
    @State private var activePerformanceId: String = ""
    @State private var activePerformanceStartTime: Date = Date()
    
    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()
            
            // Check if already live
            if let activePerf = viewModel.activePerformance, activePerf.isLive {
                // Already live - show active performance directly
                ActivePerformanceView(
                    performanceId: activePerf.id,
                    location: activePerf.location,
                    address: activePerf.address,
                    performanceNote: activePerf.description,
                    startTime: activePerf.startTime
                )
            } else {
                // Not live - show go live form
                goLiveFormContent
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .task {
            // Check for existing active performance on load
            await viewModel.loadHomeData()
            
            // Request location if we have permission
            if viewModel.hasLocationPermission {
                viewModel.requestLocation()
            }
        }
        .navigationDestination(isPresented: $showActivePerformance) {
            ActivePerformanceView(
                performanceId: activePerformanceId,
                location: viewModel.currentLocation ?? CLLocation(latitude: 42.3601, longitude: -71.0589),
                address: viewModel.currentAddress,
                performanceNote: viewModel.performanceDescription,
                startTime: activePerformanceStartTime
            )
        }
        .sheet(isPresented: $viewModel.showLocationPermissionSheet) {
            LocationPermissionView(
                onPermissionGranted: {
                    Task {
                        await viewModel.requestLocationForGoLive()
                    }
                },
                onPermissionDenied: {
                    // User declined, show error
                    viewModel.errorMessage = "Location permission is required to start a GoLive session."
                    viewModel.showError = true
                },
                requestAlwaysAuthorization: true
            )
        }
        .sheet(isPresented: $viewModel.showBackgroundLocationPrompt) {
            BackgroundLocationPromptView(
                onAllow: {
                    viewModel.requestBackgroundLocation()
                },
                onSkip: {
                    // User can continue without background location
                    print("[GoLiveView] User skipped background location")
                }
            )
        }
        .alert("Error", isPresented: $viewModel.showError) {
            if viewModel.locationError?.shouldOpenSettings == true {
                Button("Open Settings") {
                    LocationService.openAppSettings()
                }
                Button("Cancel", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: {
            Text(viewModel.errorMessage ?? "An error occurred")
        }
        .onAppear {
            // Request location if we have permission but no location
            if viewModel.hasLocationPermission && viewModel.currentLocation == nil {
                viewModel.requestLocation()
            }
        }
    }
    
    // MARK: - Go Live Form Content
    
    private var goLiveFormContent: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(spacing: Spacing.xxl) {
                    // Top Icon
                    TopIconSection()
                    
                    // Title Section
                    TitleSection()
                    
                    // Location Permission Banner (if needed)
                    if viewModel.needsLocationPermission {
                        LocationPermissionBanner(
                            onRequestPermission: {
                                Task {
                                    await viewModel.requestLocationForGoLive()
                                }
                            }
                        )
                    }
                    
                    // Performance Title Section
                    PerformanceTitleSection(title: $viewModel.performanceTitle)
                    
                    // Location Section
                    LocationSection(
                        address: viewModel.currentAddress,
                        isLoading: viewModel.isLoadingLocation,
                        hasPermission: viewModel.hasLocationPermission,
                        onChangeLocation: viewModel.changeLocation,
                        onRequestPermission: {
                            viewModel.showLocationPermissionSheet = true
                        }
                    )
                    
                    // Background Location Notice (if needed)
                    // Note: This notice won't disappear in Simulator since it only supports "When In Use"
                    // On real devices, granting "Always" permission will hide this notice
                    #if !targetEnvironment(simulator)
                    if viewModel.hasLocationPermission && !viewModel.hasBackgroundLocationPermission {
                        BackgroundLocationNotice(
                            onEnable: {
                                viewModel.showBackgroundLocationPrompt = true
                            }
                        )
                    }
                    #endif
                    
                    // Performance Description Section
                    PerformanceDescriptionSection(description: $viewModel.performanceDescription)
                    
                    // Spacer for bottom button
                    Spacer()
                        .frame(height: 100)
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.top, Spacing.xl)
                .padding(.bottom, Spacing.md)
            }
            .scrollDismissesKeyboard(.interactively)
            
            // Bottom Button - Fixed at bottom
            BottomButtonSection(
                isEnabled: viewModel.canStartPerformance,
                isLoading: viewModel.isStartingPerformance,
                needsPermission: viewModel.needsLocationPermission,
                onGoLive: {
                    Task {
                        let success = await viewModel.startPerformance()
                        if success, let perf = viewModel.activePerformance {
                            activePerformanceId = perf.id
                            activePerformanceStartTime = perf.startTime
                            showActivePerformance = true
                        }
                    }
                },
                onRequestPermission: {
                    Task {
                        await viewModel.requestLocationForGoLive()
                    }
                }
            )
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

// MARK: - Top Icon Section

private struct TopIconSection: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(AppColors.primary.opacity(0.1))
                .frame(width: 100, height: 100)
            
            Image(systemName: "music.mic")
                .font(.system(size: 40, weight: .medium))
                .foregroundColor(AppColors.primary)
        }
        .padding(.top, Spacing.lg)
    }
}

// MARK: - Title Section

private struct TitleSection: View {
    var body: some View {
        VStack(spacing: Spacing.xs) {
            Text("Start Performing")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Text("Let your audience find you")
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
        }
    }
}

// MARK: - Location Permission Banner

private struct LocationPermissionBanner: View {
    let onRequestPermission: () -> Void
    
    var body: some View {
        VStack(spacing: Spacing.md) {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "location.slash.fill")
                    .foregroundColor(AppColors.warning)
                
                Text("Location permission required")
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
            }
            
            Text("We need your location to show your performance on the map and help listeners find you.")
                .font(Typography.Body.small)
                .foregroundColor(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            
            Button(action: onRequestPermission) {
                Text("Enable Location")
                    .font(Typography.Body.medium)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(AppColors.primary)
                    .cornerRadius(22)
            }
        }
        .padding(Spacing.md)
        .background(AppColors.warning.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppColors.warning.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Performance Title Section

private struct PerformanceTitleSection: View {
    @Binding var title: String
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Performance Title")
                .font(Typography.Body.medium)
                .fontWeight(.semibold)
                .foregroundColor(AppColors.textPrimary)
            
            TextField("e.g., Evening Jazz Session", text: $title)
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textPrimary)
                .padding(Spacing.md)
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isFocused ? AppColors.primary : AppColors.border, lineWidth: 1)
                )
                .shadow(color: AppColors.shadow.opacity(0.08), radius: 8, x: 0, y: 2)
                .focused($isFocused)
        }
    }
}

// MARK: - Location Section

private struct LocationSection: View {
    let address: String?
    let isLoading: Bool
    let hasPermission: Bool
    let onChangeLocation: () -> Void
    let onRequestPermission: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: "location.fill")
                    .font(.body)
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Current Location")
                    .font(Typography.Body.medium)
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.textPrimary)
            }
            
            VStack(alignment: .leading, spacing: Spacing.md) {
                if !hasPermission {
                    // No permission state
                    Button(action: onRequestPermission) {
                        HStack {
                            Image(systemName: "location.slash")
                                .foregroundColor(AppColors.textTertiary)
                            Text("Tap to enable location")
                                .font(Typography.Body.medium)
                                .foregroundColor(AppColors.textTertiary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Spacing.md)
                    }
                } else if isLoading {
                    HStack {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Getting location...")
                            .font(Typography.Body.small)
                            .foregroundColor(AppColors.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.md)
                } else if let address = address {
                    Text(address)
                        .font(Typography.Body.medium)
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(Spacing.md)
                } else {
                    Text("Location not available")
                        .font(Typography.Body.medium)
                        .foregroundColor(AppColors.textTertiary)
                        .padding(Spacing.md)
                }
                
                if hasPermission {
                    Button(action: onChangeLocation) {
                        Text("Refresh Location")
                            .font(Typography.Body.medium)
                            .fontWeight(.medium)
                            .foregroundColor(AppColors.primary)
                    }
                    .padding(.horizontal, Spacing.md)
                    .padding(.bottom, Spacing.sm)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(AppColors.border, lineWidth: 1)
            )
            .shadow(color: AppColors.shadow.opacity(0.08), radius: 8, x: 0, y: 2)
        }
    }
}

// MARK: - Background Location Notice

private struct BackgroundLocationNotice: View {
    let onEnable: () -> Void
    
    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: "info.circle.fill")
                .foregroundColor(AppColors.info)
            
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Enable background location?")
                    .font(Typography.Body.small)
                    .fontWeight(.medium)
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Keep your location updated when the app is minimized.")
                    .font(Typography.Caption.small)
                    .foregroundColor(AppColors.textSecondary)
            }
            
            Spacer()
            
            Button("Enable") {
                onEnable()
            }
            .font(Typography.Body.small)
            .fontWeight(.semibold)
            .foregroundColor(AppColors.primary)
        }
        .padding(Spacing.md)
        .background(AppColors.info.opacity(0.1))
        .cornerRadius(12)
    }
}

// MARK: - Performance Description Section

private struct PerformanceDescriptionSection: View {
    @Binding var description: String
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Description (Optional)")
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
            
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isFocused ? AppColors.primary : AppColors.border, lineWidth: 1)
                    )
                    .shadow(color: AppColors.shadow.opacity(0.08), radius: 8, x: 0, y: 2)
                
                TextEditor(text: $description)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textPrimary)
                    .padding(Spacing.sm)
                    .frame(minHeight: 100)
                    .focused($isFocused)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                
                // Placeholder
                if description.isEmpty && !isFocused {
                    Text("e.g., Playing acoustic covers near the fountain...")
                        .font(Typography.Body.medium)
                        .foregroundColor(AppColors.textTertiary)
                        .padding(.horizontal, Spacing.md)
                        .padding(.vertical, Spacing.md + 2)
                        .allowsHitTesting(false)
                }
            }
            .frame(height: 120)
        }
    }
}

// MARK: - Bottom Button Section

private struct BottomButtonSection: View {
    let isEnabled: Bool
    let isLoading: Bool
    let needsPermission: Bool
    let onGoLive: () -> Void
    let onRequestPermission: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            Divider()
                .background(AppColors.border)
            
            Button(action: {
                if needsPermission {
                    onRequestPermission()
                } else {
                    onGoLive()
                }
            }) {
                HStack(spacing: Spacing.sm) {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.9)
                    } else {
                        Text(needsPermission ? "Enable Location to Go Live" : "Go Live")
                            .font(.system(size: 18, weight: .semibold))
                        
                        Image(systemName: needsPermission ? "location.fill" : "music.mic")
                            .font(.system(size: 16, weight: .semibold))
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    (isEnabled || needsPermission) && !isLoading
                        ? AppColors.primary
                        : AppColors.neutral400
                )
                .cornerRadius(28)
            }
            .disabled((!isEnabled && !needsPermission) || isLoading)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .background(AppColors.background)
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationView {
        GoLiveView()
    }
}
