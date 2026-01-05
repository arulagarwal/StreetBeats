//
//  LocationService.swift
//  StreetBeats
//
//  Real CoreLocation service for production use
//  Handles location permissions, updates, and background tracking for GoLive
//

import Foundation
import Combine
import CoreLocation
import UIKit

/// Production location service using CoreLocation
/// Manages location permissions, real-time updates, and background tracking for GoLive sessions
final class LocationService: NSObject, LocationServiceProtocol {
    
    // MARK: - Singleton
    static let shared = LocationService()
    
    // MARK: - Private Properties
    private let locationManager: CLLocationManager
    private let geocoder: CLGeocoder
    
    // Subjects for Combine publishers
    private let locationSubject = CurrentValueSubject<CLLocation?, Never>(nil)
    private let authorizationSubject = CurrentValueSubject<CLAuthorizationStatus, Never>(.notDetermined)
    private let errorSubject = PassthroughSubject<LocationError, Never>()
    private let addressSubject = CurrentValueSubject<String?, Never>(nil)
    
    // Location request continuations for async/await (supports multiple concurrent requests)
    private var locationContinuations: [UUID: CheckedContinuation<CLLocation, Error>] = [:]
    private var authorizationContinuation: CheckedContinuation<Bool, Never>?
    private let continuationLock = NSLock()
    
    // Flag to track if a location request is in progress
    private var isRequestingLocation = false
    
    // Tracking state
    private var _isTrackingInBackground = false
    private var backgroundTaskIdentifier: UIBackgroundTaskIdentifier = .invalid
    private var _isLocationServicesEnabled: Bool = true  // Cached value, updated in delegate
    
    // Configuration
    private let defaultTimeout: TimeInterval = 15.0
    private let highAccuracyDistance: CLLocationDistance = 10.0 // meters
    private let backgroundUpdateDistance: CLLocationDistance = 50.0 // meters
    
    // MARK: - Publishers (Protocol Conformance)
    
    var locationPublisher: AnyPublisher<CLLocation, Never> {
        locationSubject
            .compactMap { $0 }
            .eraseToAnyPublisher()
    }
    
    var authorizationStatusPublisher: AnyPublisher<CLAuthorizationStatus, Never> {
        authorizationSubject.eraseToAnyPublisher()
    }
    
    var errorPublisher: AnyPublisher<LocationError, Never> {
        errorSubject.eraseToAnyPublisher()
    }
    
    var addressPublisher: AnyPublisher<String?, Never> {
        addressSubject.eraseToAnyPublisher()
    }
    
    // MARK: - Properties (Protocol Conformance)
    
    var currentLocation: CLLocation? {
        locationSubject.value
    }
    
    var authorizationStatus: CLAuthorizationStatus {
        authorizationSubject.value
    }
    
    var isLocationServicesEnabled: Bool {
        _isLocationServicesEnabled
    }
    
    var hasRequiredAuthorization: Bool {
        let status = authorizationStatus
        return status == .authorizedAlways || status == .authorizedWhenInUse
    }
    
    var isTrackingInBackground: Bool {
        _isTrackingInBackground
    }
    
    var currentAddress: String? {
        addressSubject.value
    }
    
    // MARK: - Initialization
    
    private override init() {
        self.locationManager = CLLocationManager()
        self.geocoder = CLGeocoder()
        
        super.init()
        
        configureLocationManager()
    }
    
    private func configureLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = highAccuracyDistance
        locationManager.activityType = .fitness // Appropriate for street performers
        locationManager.pausesLocationUpdatesAutomatically = false
        
        // Update initial authorization status
        authorizationSubject.send(locationManager.authorizationStatus)
        
        // Check location services enabled on background thread to avoid UI warning
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let enabled = CLLocationManager.locationServicesEnabled()
            DispatchQueue.main.async {
                self?._isLocationServicesEnabled = enabled
            }
        }
    }
    
    // MARK: - Authorization Methods
    
    func requestWhenInUseAuthorization() {
        guard authorizationStatus == .notDetermined else {
            print("LocationService: Authorization already determined: \(authorizationStatus.displayName)")
            return
        }
        
        print("LocationService: Requesting When In Use authorization")
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestAlwaysAuthorization() {
        let currentStatus = authorizationStatus
        
        guard currentStatus == .notDetermined || currentStatus == .authorizedWhenInUse else {
            print("LocationService: Cannot request Always authorization from status: \(currentStatus.displayName)")
            return
        }
        
        print("LocationService: Requesting Always authorization")
        locationManager.requestAlwaysAuthorization()
    }
    
    func requestGoLiveAuthorization() async -> Bool {
        // Check if location services are enabled
        guard isLocationServicesEnabled else {
            errorSubject.send(.servicesDisabled)
            return false
        }
        
        let currentStatus = authorizationStatus
        
        switch currentStatus {
        case .authorizedAlways:
            // Already have full authorization
            return true
            
        case .authorizedWhenInUse:
            // We have basic authorization, but need Always for background
            // Return true but also request Always for better UX
            requestAlwaysAuthorization()
            return true
            
        case .notDetermined:
            // Need to request authorization
            return await withCheckedContinuation { continuation in
                self.authorizationContinuation = continuation
                self.requestWhenInUseAuthorization()
                
                // Timeout after 60 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
                    if let cont = self?.authorizationContinuation {
                        self?.authorizationContinuation = nil
                        cont.resume(returning: self?.hasRequiredAuthorization ?? false)
                    }
                }
            }
            
        case .denied:
            errorSubject.send(.authorizationDenied)
            return false
            
        case .restricted:
            errorSubject.send(.authorizationRestricted)
            return false
            
        @unknown default:
            return false
        }
    }
    
    // MARK: - Location Tracking Methods
    
    func startUpdatingLocation() {
        guard hasRequiredAuthorization else {
            print("LocationService: Cannot start updates - no authorization")
            errorSubject.send(.authorizationDenied)
            return
        }
        
        print("LocationService: Starting location updates")
        locationManager.startUpdatingLocation()
    }
    
    func stopUpdatingLocation() {
        print("LocationService: Stopping location updates")
        locationManager.stopUpdatingLocation()
    }
    
    func requestCurrentLocation() async throws -> CLLocation {
        // Check authorization first
        guard hasRequiredAuthorization else {
            throw LocationError.authorizationDenied
        }
        
        guard isLocationServicesEnabled else {
            throw LocationError.servicesDisabled
        }
        
        // If we have a recent location (less than 30 seconds old), return it
        if let location = currentLocation,
           Date().timeIntervalSince(location.timestamp) < 30 {
            return location
        }
        
        // Generate unique ID for this request
        let requestId = UUID()
        
        // Request new location
        return try await withCheckedThrowingContinuation { continuation in
            // Safely add continuation to dictionary
            continuationLock.lock()
            locationContinuations[requestId] = continuation
            
            // Only request location if not already requesting
            if !isRequestingLocation {
                isRequestingLocation = true
                continuationLock.unlock()
                locationManager.requestLocation()
            } else {
                continuationLock.unlock()
            }
            
            // Timeout for this specific request
            DispatchQueue.main.asyncAfter(deadline: .now() + defaultTimeout) { [weak self] in
                guard let self = self else { return }
                self.continuationLock.lock()
                if let cont = self.locationContinuations.removeValue(forKey: requestId) {
                    self.continuationLock.unlock()
                    cont.resume(throwing: LocationError.timeout)
                } else {
                    self.continuationLock.unlock()
                }
            }
        }
    }
    
    // MARK: - Background Location Methods
    
    func startBackgroundLocationUpdates() {
        guard authorizationStatus == .authorizedAlways else {
            print("LocationService: Cannot start background updates - need Always authorization")
            errorSubject.send(.backgroundNotAuthorized)
            
            // Request Always authorization if we only have When In Use
            if authorizationStatus == .authorizedWhenInUse {
                requestAlwaysAuthorization()
            }
            return
        }
        
        print("LocationService: Starting background location updates")
        
        // Configure for background updates
        // Note: Setting allowsBackgroundLocationUpdates can crash on iOS 26 simulators
        // due to a known Apple bug. We wrap this in a check for simulator environment.
        #if targetEnvironment(simulator)
        // On simulator, defer background location setup to avoid iOS 26 crash
        // The crash occurs due to an internal assertion: CLClientIsBackgroundable
        print("LocationService: Running on simulator - deferring background location to avoid iOS 26 bug")
        locationManager.distanceFilter = backgroundUpdateDistance
        locationManager.startUpdatingLocation()
        _isTrackingInBackground = true
        
        // Schedule background location enablement for when app actually backgrounds
        NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self = self, self._isTrackingInBackground else { return }
            self.locationManager.allowsBackgroundLocationUpdates = true
            self.locationManager.showsBackgroundLocationIndicator = true
        }
        #else
        // On real device, enable immediately
        locationManager.allowsBackgroundLocationUpdates = true
        locationManager.showsBackgroundLocationIndicator = true
        locationManager.distanceFilter = backgroundUpdateDistance
        
        // Start significant location changes as backup
        locationManager.startMonitoringSignificantLocationChanges()
        
        // Start standard updates
        locationManager.startUpdatingLocation()
        
        _isTrackingInBackground = true
        #endif
        
        // Begin background task to ensure updates continue briefly after app backgrounds
        beginBackgroundTask()
    }
    
    func stopBackgroundLocationUpdates() {
        print("LocationService: Stopping background location updates")
        
        #if targetEnvironment(simulator)
        // Remove the background notification observer on simulator
        NotificationCenter.default.removeObserver(
            self,
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        #endif
        
        locationManager.allowsBackgroundLocationUpdates = false
        locationManager.showsBackgroundLocationIndicator = false
        locationManager.distanceFilter = highAccuracyDistance
        
        locationManager.stopMonitoringSignificantLocationChanges()
        locationManager.stopUpdatingLocation()
        
        _isTrackingInBackground = false
        
        endBackgroundTask()
    }
    
    // MARK: - Background Task Management
    
    private func beginBackgroundTask() {
        guard backgroundTaskIdentifier == .invalid else { return }
        
        backgroundTaskIdentifier = UIApplication.shared.beginBackgroundTask(withName: "GoLiveLocationUpdate") { [weak self] in
            self?.endBackgroundTask()
        }
        
        print("LocationService: Started background task: \(backgroundTaskIdentifier)")
    }
    
    private func endBackgroundTask() {
        guard backgroundTaskIdentifier != .invalid else { return }
        
        print("LocationService: Ending background task: \(backgroundTaskIdentifier)")
        UIApplication.shared.endBackgroundTask(backgroundTaskIdentifier)
        backgroundTaskIdentifier = .invalid
    }
    
    // MARK: - Geocoding Methods
    
    func reverseGeocode(_ location: CLLocation) async throws -> String {
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            
            guard let placemark = placemarks.first else {
                throw LocationError.geocodingFailed("No address found")
            }
            
            let address = formatAddress(from: placemark)
            
            // Update the address subject if this is the current location
            if let currentLoc = currentLocation,
               location.distance(from: currentLoc) < 100 {
                addressSubject.send(address)
            }
            
            return address
        } catch let error as LocationError {
            throw error
        } catch {
            throw LocationError.geocodingFailed(error.localizedDescription)
        }
    }
    
    func reverseGeocodeCurrentLocation() async throws -> String {
        guard let location = currentLocation else {
            throw LocationError.locationUnknown
        }
        
        return try await reverseGeocode(location)
    }
    
    private func formatAddress(from placemark: CLPlacemark) -> String {
        var components: [String] = []
        
        // Street address
        if let name = placemark.name, !name.isEmpty {
            // Check if name is just numbers (street number) - skip it
            if name.rangeOfCharacter(from: CharacterSet.decimalDigits.inverted) != nil {
                components.append(name)
            }
        }
        
        // Street
        if let street = placemark.thoroughfare, !components.contains(street) {
            if let subThoroughfare = placemark.subThoroughfare {
                components.append("\(subThoroughfare) \(street)")
            } else if !components.isEmpty {
                // Don't add street if we already have a name
            } else {
                components.append(street)
            }
        }
        
        // Neighborhood/Area
        if let area = placemark.subLocality, components.isEmpty {
            components.append(area)
        }
        
        // City and State
        var cityState: [String] = []
        if let city = placemark.locality {
            cityState.append(city)
        }
        if let state = placemark.administrativeArea {
            cityState.append(state)
        }
        if let postalCode = placemark.postalCode {
            cityState.append(postalCode)
        }
        
        if !cityState.isEmpty {
            components.append(cityState.joined(separator: ", "))
        }
        
        return components.joined(separator: "\n")
    }
    
    // MARK: - Utility Methods
    
    func distance(from: CLLocation, to: CLLocation) -> CLLocationDistance {
        return from.distance(from: to)
    }
    
    func isLocation(_ location: CLLocation, withinRadius radiusMeters: Double, of center: CLLocation) -> Bool {
        return location.distance(from: center) <= radiusMeters
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationService: CLLocationManagerDelegate {
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        // Filter out invalid locations
        guard location.horizontalAccuracy >= 0,
              location.horizontalAccuracy < 100 else { // Within 100m accuracy
            print("LocationService: Ignoring inaccurate location: \(location.horizontalAccuracy)m")
            return
        }
        
        // Filter out old locations
        guard abs(location.timestamp.timeIntervalSinceNow) < 60 else {
            print("LocationService: Ignoring old location")
            return
        }
        
        print("LocationService: Received location update - accuracy: \(location.horizontalAccuracy)m")
        
        // Update location subject
        locationSubject.send(location)
        
        // Resume all waiting continuations
        continuationLock.lock()
        let continuationsToResume = locationContinuations
        locationContinuations.removeAll()
        isRequestingLocation = false
        continuationLock.unlock()
        
        for (_, continuation) in continuationsToResume {
            continuation.resume(returning: location)
        }
        
        // Auto-geocode in background
        Task {
            do {
                let _ = try await reverseGeocode(location)
            } catch {
                print("LocationService: Auto-geocode failed: \(error.localizedDescription)")
            }
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("LocationService: Location error - \(error.localizedDescription)")
        
        let locationError: LocationError
        
        if let clError = error as? CLError {
            switch clError.code {
            case .denied:
                locationError = .authorizationDenied
            case .locationUnknown:
                locationError = .locationUnknown
            case .network:
                locationError = .networkError
            default:
                locationError = .locationUnavailable
            }
        } else {
            locationError = .locationUnavailable
        }
        
        errorSubject.send(locationError)
        
        // Resume all waiting continuations with error
        continuationLock.lock()
        let continuationsToResume = locationContinuations
        locationContinuations.removeAll()
        isRequestingLocation = false
        continuationLock.unlock()
        
        for (_, continuation) in continuationsToResume {
            continuation.resume(throwing: locationError)
        }
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        print("LocationService: Authorization changed to: \(status.displayName)")
        
        // Update cached location services enabled state (called from delegate, so it's safe)
        _isLocationServicesEnabled = CLLocationManager.locationServicesEnabled()
        
        authorizationSubject.send(status)
        
        // Handle authorization continuation
        if let continuation = authorizationContinuation {
            authorizationContinuation = nil
            continuation.resume(returning: status.allowsForegroundLocation)
        }
        
        // Send appropriate error if denied
        switch status {
        case .denied:
            errorSubject.send(.authorizationDenied)
        case .restricted:
            errorSubject.send(.authorizationRestricted)
        default:
            break
        }
        
        // If we got Always authorization and were waiting for background, start it
        // Note: On iOS 26 simulators, setting allowsBackgroundLocationUpdates immediately
        // can crash. We defer it until the app actually enters background.
        #if !targetEnvironment(simulator)
        if status == .authorizedAlways && _isTrackingInBackground {
            locationManager.allowsBackgroundLocationUpdates = true
        }
        #endif
    }
}

// MARK: - Settings Helper Extension

extension LocationService {
    /// Opens the app settings page for the user to change permissions
    static func openAppSettings() {
        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else {
            return
        }
        
        if UIApplication.shared.canOpenURL(settingsURL) {
            UIApplication.shared.open(settingsURL)
        }
    }
}
