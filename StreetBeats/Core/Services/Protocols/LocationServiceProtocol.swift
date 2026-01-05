//
//  LocationServiceProtocol.swift
//  StreetBeats
//
//  Location service protocol for dependency injection
//  Defines the contract for CoreLocation operations
//

import Foundation
import Combine
import CoreLocation

/// Protocol defining location service operations
/// Implemented by LocationService for real CoreLocation functionality
protocol LocationServiceProtocol: AnyObject {
    
    // MARK: - Publishers
    
    /// Publisher that emits current location updates
    var locationPublisher: AnyPublisher<CLLocation, Never> { get }
    
    /// Publisher that emits authorization status changes
    var authorizationStatusPublisher: AnyPublisher<CLAuthorizationStatus, Never> { get }
    
    /// Publisher that emits location errors
    var errorPublisher: AnyPublisher<LocationError, Never> { get }
    
    /// Publisher that emits reverse-geocoded address updates
    var addressPublisher: AnyPublisher<String?, Never> { get }
    
    // MARK: - Properties
    
    /// Current location (if available)
    var currentLocation: CLLocation? { get }
    
    /// Current authorization status
    var authorizationStatus: CLAuthorizationStatus { get }
    
    /// Whether location services are enabled on the device
    var isLocationServicesEnabled: Bool { get }
    
    /// Whether the app has sufficient authorization for GoLive
    var hasRequiredAuthorization: Bool { get }
    
    /// Whether background location updates are currently active
    var isTrackingInBackground: Bool { get }
    
    /// Current address string (reverse geocoded)
    var currentAddress: String? { get }
    
    // MARK: - Authorization Methods
    
    /// Request "When In Use" location authorization
    /// This is the minimum required for GoLive functionality
    func requestWhenInUseAuthorization()
    
    /// Request "Always" location authorization
    /// Required for background location updates during GoLive
    func requestAlwaysAuthorization()
    
    /// Check and request appropriate authorization for GoLive
    /// Will request "When In Use" first, then prompt for "Always" if needed
    func requestGoLiveAuthorization() async -> Bool
    
    // MARK: - Location Tracking Methods
    
    /// Start receiving location updates (foreground only)
    func startUpdatingLocation()
    
    /// Stop receiving location updates
    func stopUpdatingLocation()
    
    /// Request a single location update
    /// - Returns: The current location
    /// - Throws: LocationError if location cannot be determined
    func requestCurrentLocation() async throws -> CLLocation
    
    // MARK: - Background Location Methods (for GoLive)
    
    /// Start background location updates for an active GoLive session
    /// Requires "Always" authorization
    func startBackgroundLocationUpdates()
    
    /// Stop background location updates when GoLive session ends
    func stopBackgroundLocationUpdates()
    
    // MARK: - Geocoding Methods
    
    /// Reverse geocode a location to get a human-readable address
    /// - Parameter location: The CLLocation to geocode
    /// - Returns: A formatted address string
    /// - Throws: LocationError if geocoding fails
    func reverseGeocode(_ location: CLLocation) async throws -> String
    
    /// Reverse geocode the current location
    /// - Returns: A formatted address string for the current location
    /// - Throws: LocationError if geocoding fails or no current location
    func reverseGeocodeCurrentLocation() async throws -> String
    
    // MARK: - Utility Methods
    
    /// Calculate distance between two locations
    /// - Parameters:
    ///   - from: Starting location
    ///   - to: Destination location
    /// - Returns: Distance in meters
    func distance(from: CLLocation, to: CLLocation) -> CLLocationDistance
    
    /// Check if a location is within a specified radius of another location
    /// - Parameters:
    ///   - location: The location to check
    ///   - center: The center point
    ///   - radiusMeters: The radius in meters
    /// - Returns: True if location is within the radius
    func isLocation(_ location: CLLocation, withinRadius radiusMeters: Double, of center: CLLocation) -> Bool
}

// MARK: - Location Error Types

public enum LocationError: LocalizedError, Equatable {
    case servicesDisabled
    case authorizationDenied
    case authorizationRestricted
    case authorizationNotDetermined
    case locationUnknown
    case locationUnavailable
    case geocodingFailed(String)
    case backgroundNotAuthorized
    case timeout
    case networkError
    
    public var errorDescription: String? {
        switch self {
        case .servicesDisabled:
            return "Location services are disabled. Please enable them in Settings."
        case .authorizationDenied:
            return "Location access was denied. Please enable it in Settings to use GoLive."
        case .authorizationRestricted:
            return "Location access is restricted on this device."
        case .authorizationNotDetermined:
            return "Location permission has not been requested yet."
        case .locationUnknown:
            return "Unable to determine your location. Please try again."
        case .locationUnavailable:
            return "Location is currently unavailable. Please check your connection."
        case .geocodingFailed(let reason):
            return "Unable to determine address: \(reason)"
        case .backgroundNotAuthorized:
            return "Background location access is required to keep your GoLive session active when the app is minimized."
        case .timeout:
            return "Location request timed out. Please try again."
        case .networkError:
            return "Network error while getting location. Please check your connection."
        }
    }
    
    public var recoverySuggestion: String? {
        switch self {
        case .servicesDisabled, .authorizationDenied:
            return "Go to Settings > Privacy > Location Services to enable location access for StreetBeats."
        case .authorizationRestricted:
            return "Contact your device administrator to enable location access."
        case .backgroundNotAuthorized:
            return "Go to Settings > StreetBeats > Location and select 'Always' to enable background location."
        case .locationUnknown, .locationUnavailable, .timeout:
            return "Make sure you have a clear view of the sky and try again."
        case .networkError:
            return "Check your internet connection and try again."
        default:
            return nil
        }
    }
    
    /// Whether this error can potentially be resolved by the user
    public var isRecoverable: Bool {
        switch self {
        case .authorizationRestricted:
            return false
        default:
            return true
        }
    }
    
    /// Whether this error should prompt the user to open Settings
    public var shouldOpenSettings: Bool {
        switch self {
        case .servicesDisabled, .authorizationDenied, .backgroundNotAuthorized:
            return true
        default:
            return false
        }
    }
}

// MARK: - Location Authorization Helper

extension CLAuthorizationStatus {
    /// Human-readable description of the authorization status
    var displayName: String {
        switch self {
        case .notDetermined:
            return "Not Determined"
        case .restricted:
            return "Restricted"
        case .denied:
            return "Denied"
        case .authorizedAlways:
            return "Always"
        case .authorizedWhenInUse:
            return "When In Use"
        @unknown default:
            return "Unknown"
        }
    }
    
    /// Whether this status allows foreground location access
    var allowsForegroundLocation: Bool {
        switch self {
        case .authorizedAlways, .authorizedWhenInUse:
            return true
        default:
            return false
        }
    }
    
    /// Whether this status allows background location access
    var allowsBackgroundLocation: Bool {
        return self == .authorizedAlways
    }
}
