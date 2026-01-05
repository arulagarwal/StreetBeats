//
//  ListenerLocationPermissionView.swift
//  StreetBeats
//
//  Location permission view specifically for Listeners/Discovery MapView
//  Tailored messaging for discovering nearby performers
//

import SwiftUI
import CoreLocation

/// A view that handles location permission requests for Listeners
/// Uses messaging focused on discovering nearby performances
struct ListenerLocationPermissionView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = ListenerLocationPermissionViewModel()
    
    /// Callback when permission is granted
    var onPermissionGranted: (() -> Void)?
    
    /// Callback when permission is denied
    var onPermissionDenied: (() -> Void)?
    
    /// Whether to request "Always" authorization (for background map updates)
    var requestAlwaysAuthorization: Bool = false
    
    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            
            // Icon - Map focused
            ZStack {
                Circle()
                    .fill(AppColors.secondary.opacity(0.1))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "map.fill")
                    .font(.system(size: 50))
                    .foregroundColor(AppColors.secondary)
            }
            
            // Title
            Text("Discover Nearby Music")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .multilineTextAlignment(.center)
            
            // Description
            VStack(spacing: Spacing.md) {
                Text("StreetBeats uses your location to:")
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textSecondary)
                
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    PermissionBulletPoint(
                        icon: "mappin.circle.fill",
                        text: "Show live performers near you"
                    )
                    PermissionBulletPoint(
                        icon: "figure.walk",
                        text: "Calculate walking distance to performances"
                    )
                    PermissionBulletPoint(
                        icon: "bell.badge.fill",
                        text: "Notify you when favorite artists are nearby"
                    )
                    if requestAlwaysAuthorization {
                        PermissionBulletPoint(
                            icon: "location.fill.viewfinder",
                            text: "Keep finding music even when browsing other apps"
                        )
                    }
                }
                .padding(.horizontal, Spacing.lg)
            }
            
            Spacer()
            
            // Status indicator
            if viewModel.isRequesting {
                HStack(spacing: Spacing.sm) {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Requesting permission...")
                        .font(Typography.Body.small)
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            
            // Error message
            if let error = viewModel.error {
                VStack(spacing: Spacing.sm) {
                    Text(error.errorDescription ?? "An error occurred")
                        .font(Typography.Body.small)
                        .foregroundColor(AppColors.error)
                        .multilineTextAlignment(.center)
                    
                    if error.shouldOpenSettings {
                        Button("Open Settings") {
                            LocationService.openAppSettings()
                        }
                        .font(Typography.Body.small)
                        .foregroundColor(AppColors.primary)
                    }
                }
                .padding(.horizontal, Spacing.lg)
            }
            
            // Buttons
            VStack(spacing: Spacing.md) {
                // Primary action button
                Button(action: {
                    Task {
                        await viewModel.requestPermission(alwaysAuthorization: requestAlwaysAuthorization)
                        
                        if viewModel.hasRequiredPermission {
                            onPermissionGranted?()
                            dismiss()
                        }
                    }
                }) {
                    HStack {
                        Image(systemName: viewModel.permissionDenied ? "gear" : "location.fill")
                        Text(viewModel.permissionDenied ? "Open Settings" : "Enable Location")
                    }
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(AppColors.secondary)
                    .cornerRadius(28)
                }
                .disabled(viewModel.isRequesting)
                
                // Skip button
                if !viewModel.permissionDenied {
                    Button("Explore Without Location") {
                        onPermissionDenied?()
                        dismiss()
                    }
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textSecondary)
                }
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.bottom, Spacing.xl)
        }
        .background(AppColors.background)
        .onAppear {
            viewModel.checkCurrentStatus()
        }
        .onChange(of: viewModel.hasRequiredPermission) { _, hasPermission in
            if hasPermission {
                onPermissionGranted?()
                dismiss()
            }
        }
    }
}

// MARK: - Permission Bullet Point (reused)

private struct PermissionBulletPoint: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(AppColors.secondary)
                .frame(width: 24)
            
            Text(text)
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Listener Location Permission ViewModel

@Observable
@MainActor
final class ListenerLocationPermissionViewModel {
    var isRequesting = false
    var hasRequiredPermission = false
    var permissionDenied = false
    var error: LocationError?
    
    private let locationService: LocationServiceProtocol
    
    init() {
        self.locationService = ServiceContainer.shared.locationService
    }
    
    func checkCurrentStatus() {
        let status = locationService.authorizationStatus
        hasRequiredPermission = status.allowsForegroundLocation
        permissionDenied = status == .denied
    }
    
    func requestPermission(alwaysAuthorization: Bool) async {
        error = nil
        isRequesting = true
        
        defer { isRequesting = false }
        
        // If already denied, direct to settings
        if permissionDenied {
            LocationService.openAppSettings()
            return
        }
        
        // Request When In Use first (sufficient for map discovery)
        locationService.requestWhenInUseAuthorization()
        
        // Wait for response
        try? await Task.sleep(nanoseconds: 1_500_000_000) // 1.5 seconds
        
        let status = locationService.authorizationStatus
        
        if status.allowsForegroundLocation {
            hasRequiredPermission = true
            
            // If Always authorization requested (for background map updates)
            if alwaysAuthorization && status == .authorizedWhenInUse {
                locationService.requestAlwaysAuthorization()
            }
        } else {
            switch status {
            case .denied:
                permissionDenied = true
                error = .authorizationDenied
            case .restricted:
                error = .authorizationRestricted
            default:
                break
            }
        }
    }
}

// MARK: - Map Background Location Prompt

/// A sheet explaining why background location helps for continuous map discovery
struct MapBackgroundLocationPromptView: View {
    @Environment(\.dismiss) private var dismiss
    
    var onAllow: () -> Void
    var onSkip: () -> Void
    
    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            
            // Icon
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "map.fill")
                    .font(.system(size: 40))
                    .foregroundColor(AppColors.primary)
                    .overlay(
                        Image(systemName: "location.fill")
                            .font(.system(size: 16))
                            .foregroundColor(AppColors.secondary)
                            .offset(x: 20, y: -20)
                    )
            }
            
            // Title
            Text("Stay Connected to Music")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .multilineTextAlignment(.center)
            
            // Description
            Text("Allow background location to keep discovering nearby performers even when you're using other apps or your phone is in your pocket.\n\nYou'll get notified when your favorite artists start performing nearby!")
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.lg)
            
            Spacer()
            
            // Buttons
            VStack(spacing: Spacing.md) {
                Button(action: {
                    onAllow()
                    dismiss()
                }) {
                    Text("Enable Background Location")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(AppColors.primary)
                        .cornerRadius(28)
                }
                
                Button("Keep Location While Using App") {
                    onSkip()
                    dismiss()
                }
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.bottom, Spacing.xl)
        }
        .background(AppColors.background)
    }
}

// MARK: - Previews

#Preview("Listener Permission View") {
    ListenerLocationPermissionView(
        onPermissionGranted: { print("Granted") },
        onPermissionDenied: { print("Denied") }
    )
}

#Preview("Background Location Prompt") {
    MapBackgroundLocationPromptView(
        onAllow: { print("Allow") },
        onSkip: { print("Skip") }
    )
}
