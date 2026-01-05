//
//  LocationPermissionView.swift
//  StreetBeats
//
//  Reusable view for requesting and handling location permissions
//  Used in GoLive flow to ensure proper authorization
//

import SwiftUI
import CoreLocation

/// A view that handles location permission requests with a user-friendly UI
struct LocationPermissionView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = LocationPermissionViewModel()
    
    /// Callback when permission is granted
    var onPermissionGranted: (() -> Void)?
    
    /// Callback when permission is denied
    var onPermissionDenied: (() -> Void)?
    
    /// Whether to request "Always" authorization (for background updates)
    var requestAlwaysAuthorization: Bool = true
    
    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            
            // Icon
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.1))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "location.fill")
                    .font(.system(size: 50))
                    .foregroundColor(AppColors.primary)
            }
            
            // Title
            Text("Location Access Required")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .multilineTextAlignment(.center)
            
            // Description
            VStack(spacing: Spacing.md) {
                Text("StreetBeats needs your location to:")
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textSecondary)
                
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    PermissionBulletPoint(
                        icon: "mappin.and.ellipse",
                        text: "Show your performance on the map"
                    )
                    PermissionBulletPoint(
                        icon: "person.2.fill",
                        text: "Help listeners find you nearby"
                    )
                    if requestAlwaysAuthorization {
                        PermissionBulletPoint(
                            icon: "app.badge.fill",
                            text: "Keep your location updated when the app is in the background"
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
                        Image(systemName: "location.fill")
                        Text(viewModel.permissionDenied ? "Open Settings" : "Enable Location")
                    }
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(AppColors.primary)
                    .cornerRadius(28)
                }
                .disabled(viewModel.isRequesting)
                
                // Skip button (if permission is denied, they need to go to settings)
                if !viewModel.permissionDenied {
                    Button("Not Now") {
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

// MARK: - Permission Bullet Point

private struct PermissionBulletPoint: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(AppColors.primary)
                .frame(width: 24)
            
            Text(text)
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Location Permission ViewModel

@Observable
@MainActor
final class LocationPermissionViewModel {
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
        
        // Request permission
        let granted = await locationService.requestGoLiveAuthorization()
        
        if granted {
            hasRequiredPermission = true
            
            // If we need Always authorization for background, request it
            if alwaysAuthorization && locationService.authorizationStatus == .authorizedWhenInUse {
                locationService.requestAlwaysAuthorization()
            }
        } else {
            // Check what went wrong
            let status = locationService.authorizationStatus
            switch status {
            case .denied:
                permissionDenied = true
                error = .authorizationDenied
            case .restricted:
                error = .authorizationRestricted
            default:
                error = .authorizationDenied
            }
        }
    }
}

// MARK: - Background Location Prompt View

/// A sheet that explains why "Always" authorization is needed for background updates
struct BackgroundLocationPromptView: View {
    @Environment(\.dismiss) private var dismiss
    
    var onAllow: () -> Void
    var onSkip: () -> Void
    
    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            
            // Icon
            ZStack {
                Circle()
                    .fill(AppColors.secondary.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "location.fill.viewfinder")
                    .font(.system(size: 40))
                    .foregroundColor(AppColors.secondary)
            }
            
            // Title
            Text("Keep Your Location Updated")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .multilineTextAlignment(.center)
            
            // Description
            Text("For the best experience during your GoLive session, allow StreetBeats to access your location even when you're not using the app.\n\nThis ensures listeners can always find you, even if your phone is in your pocket.")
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
                    Text("Allow Background Location")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(AppColors.primary)
                        .cornerRadius(28)
                }
                
                Button("Maybe Later") {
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

// MARK: - Preview

#Preview("Permission View") {
    LocationPermissionView(
        onPermissionGranted: { print("Granted") },
        onPermissionDenied: { print("Denied") }
    )
}

#Preview("Background Prompt") {
    BackgroundLocationPromptView(
        onAllow: { print("Allow") },
        onSkip: { print("Skip") }
    )
}
