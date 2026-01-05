//
//  ServiceContainer.swift
//  StreetBeats
//
//  Centralized service container for dependency injection
//  Always uses Firebase services (no mock mode)
//

import Foundation
import SwiftUI
import Combine
import CoreLocation

/// Central container for all app services
class ServiceContainer: ObservableObject {
    
    // MARK: - Singleton
    static let shared = ServiceContainer()
    
    // MARK: - Published Properties
    @Published private(set) var isReady: Bool = false
    
    // MARK: - Services
    
    /// Authentication service
    let authService: FirebaseAuthService
    
    /// Location service - handles location permissions, updates, and tracking
    let locationService: LocationServiceProtocol
    
    /// Firestore service for database operations
    let firestoreService: FirestoreService
    
    // MARK: - Initialization
    
    private init() {
        self.authService = FirebaseAuthService()
        self.locationService = LocationService.shared
        self.firestoreService = FirestoreService.shared
        self.isReady = true
        print("[ServiceContainer] Initialized with Firebase services")
    }
    
    // MARK: - Convenience Methods
    
    /// Get the current authenticated user
    var currentUser: User? {
        authService.currentUser
    }
    
    /// Check if user is authenticated
    var isAuthenticated: Bool {
        authService.isAuthenticated
    }
    
    // MARK: - Location Service Convenience Methods
    
    /// Check if location services are available and authorized
    var hasLocationAccess: Bool {
        locationService.isLocationServicesEnabled && locationService.hasRequiredAuthorization
    }
    
    /// Check if background location is authorized (for GoLive)
    var hasBackgroundLocationAccess: Bool {
        locationService.authorizationStatus == .authorizedAlways
    }
    
    /// Current location if available
    var currentLocation: CLLocation? {
        locationService.currentLocation
    }
    
    /// Current address string if available
    var currentAddress: String? {
        locationService.currentAddress
    }
}

// MARK: - Environment Keys for SwiftUI

private struct ServiceContainerKey: EnvironmentKey {
    static let defaultValue = ServiceContainer.shared
}

extension EnvironmentValues {
    var serviceContainer: ServiceContainer {
        get { self[ServiceContainerKey.self] }
        set { self[ServiceContainerKey.self] = newValue }
    }
}

// MARK: - Location Service Environment Key

private struct LocationServiceKey: EnvironmentKey {
    static var defaultValue: LocationServiceProtocol {
        ServiceContainer.shared.locationService
    }
}

extension EnvironmentValues {
    var locationService: LocationServiceProtocol {
        get { self[LocationServiceKey.self] }
        set { self[LocationServiceKey.self] = newValue }
    }
}
