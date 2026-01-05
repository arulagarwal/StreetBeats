//
//  DiscoveryViewModel.swift
//  StreetBeats
//
//  ViewModel for Listener Discovery/Home Screen - uses Firebase
//  Integrates location services for map-based performer discovery
//

import Foundation
import Combine
import CoreLocation
import FirebaseFirestore

@MainActor
public class DiscoveryViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published public var isLoading = false
    @Published public var userName = ""
    @Published public var currentLocation: String = "Loading..."
    
    // Location State
    @Published public var userLocation: CLLocation?
    @Published public var locationAuthorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published public var isLocationEnabled = false
    @Published public var showLocationPermissionView = false
    @Published public var locationError: LocationError?
    @Published public var isTrackingUserLocation = false
    
    // Location retry tracking
    private var locationRetryCount = 0
    private let maxLocationRetries = 3
    private var lastLocationFailureTime: Date?
    private let retryCooldownSeconds: TimeInterval = 30 // Wait 30s before allowing retries again
    private var isRequestingLocation = false // Flag to prevent duplicate error handling
    
    // Map State
    @Published public var mapRegionCenter: CLLocation?
    @Published public var searchRadius: Double = 5000 // 5km default radius in meters
    
    // Live Performances
    @Published public var featuredPerformance: Performance?
    @Published public var livePerformances: [Performance] = []
    @Published public var nearbyPerformances: [Performance] = [] // Filtered by distance
    
    // Search
    @Published public var searchQuery: String = ""
    @Published public var filteredPerformances: [Performance] = []
    @Published public var isSearching: Bool = false
    
    // Following
    @Published public var followingArtists: [User] = []
    @Published public var followingCount: Int = 0
    
    // Error Handling
    @Published public var errorMessage: String?
    @Published public var showError = false
    
    // MARK: - Private Properties
    private let locationService: LocationServiceProtocol
    private let firestoreService = ServiceContainer.shared.firestoreService
    private var livePerformancesListener: ListenerRegistration?
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    public init() {
        self.locationService = ServiceContainer.shared.locationService
        setupLocationBindings()
        setupUserListener()
        setupSearchBinding()
    }
    
    deinit {
        livePerformancesListener?.remove()
    }
    
    // MARK: - Setup
    
    private func setupUserListener() {
        // Listen to current user changes to update userName
        // Note: Data loading is controlled by parent view (ListenerTabView)
        ServiceContainer.shared.authService.currentUserPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] user in
                if let user = user {
                    self?.userName = user.displayName.components(separatedBy: " ").first ?? user.displayName
                }
            }
            .store(in: &cancellables)
    }
    
    private func setupSearchBinding() {
        // Debounce search query changes to avoid filtering on every keystroke
        $searchQuery
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] query in
                self?.filterPerformances(with: query)
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Search & Filter
    
    /// Filter performances based on search query
    private func filterPerformances(with query: String) {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        // Update searching state
        isSearching = !trimmedQuery.isEmpty
        
        if trimmedQuery.isEmpty {
            // No search query - show all live performances
            filteredPerformances = livePerformances
        } else {
            // Filter by performer name, title, or genre
            filteredPerformances = livePerformances.filter { performance in
                // Check performer name
                if performance.performerName.lowercased().contains(trimmedQuery) {
                    return true
                }
                
                // Check performance title
                if performance.title.lowercased().contains(trimmedQuery) {
                    return true
                }
                
                // Check genre
                if let genre = performance.genre?.rawValue.lowercased(),
                   genre.contains(trimmedQuery) {
                    return true
                }
                
                // Check address
                if let address = performance.address?.lowercased(),
                   address.contains(trimmedQuery) {
                    return true
                }
                
                return false
            }
        }
    }
    
    /// Clear search and reset to showing all performances
    public func clearSearch() {
        searchQuery = ""
        isSearching = false
        filteredPerformances = livePerformances
    }
    
    // MARK: - Location Bindings
    
    private func setupLocationBindings() {
        // Subscribe to location updates
        locationService.locationPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] location in
                self?.userLocation = location
                self?.updateNearbyPerformances()
                
                // Update map region if tracking user
                if self?.isTrackingUserLocation == true {
                    self?.mapRegionCenter = location
                }
            }
            .store(in: &cancellables)
        
        // Subscribe to authorization status changes
        locationService.authorizationStatusPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.locationAuthorizationStatus = status
                self?.isLocationEnabled = status.allowsForegroundLocation
                
                // Auto-start location updates when authorized
                if status.allowsForegroundLocation {
                    self?.startLocationUpdates()
                }
            }
            .store(in: &cancellables)
        
        // Subscribe to address updates
        locationService.addressPublisher
            .receive(on: DispatchQueue.main)
            .compactMap { $0 }
            .sink { [weak self] address in
                // Extract city/area from address
                let cityLine = address.components(separatedBy: "\n").last ?? address
                self?.currentLocation = cityLine
            }
            .store(in: &cancellables)
        
        // Subscribe to location errors
        // Only handle errors here if they're from continuous updates, not from requestCurrentLocation
        locationService.errorPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                guard let self = self else { return }
                self.locationError = error
                
                // Only handle error if NOT from a manual request (which handles its own errors)
                if !self.isRequestingLocation {
                    print("[DiscoveryViewModel] Error from continuous updates: \(error)")
                    self.handleLocationError(error)
                } else {
                    print("[DiscoveryViewModel] Error publisher received (handled by request): \(error)")
                }
            }
            .store(in: &cancellables)
        
        // Set initial state
        locationAuthorizationStatus = locationService.authorizationStatus
        isLocationEnabled = locationService.hasRequiredAuthorization
        userLocation = locationService.currentLocation
    }
    
    // MARK: - Location Methods
    
    /// Request location permission for map functionality
    public func requestLocationPermission() {
        guard locationAuthorizationStatus == .notDetermined else {
            // If already denied, show permission view with settings link
            if locationAuthorizationStatus == .denied {
                showLocationPermissionView = true
            }
            return
        }
        
        locationService.requestWhenInUseAuthorization()
    }
    
    /// Request location permission and wait for result
    public func requestLocationPermissionAsync() async -> Bool {
        return await locationService.requestGoLiveAuthorization()
    }
    
    /// Start receiving location updates for the map
    public func startLocationUpdates() {
        guard locationService.hasRequiredAuthorization else {
            print("[DiscoveryViewModel] Cannot start location - no authorization")
            return
        }
        
        print("[DiscoveryViewModel] Starting location updates")
        locationService.startUpdatingLocation()
        isTrackingUserLocation = true
    }
    
    /// Stop receiving location updates
    public func stopLocationUpdates() {
        print("[DiscoveryViewModel] Stopping location updates")
        locationService.stopUpdatingLocation()
        isTrackingUserLocation = false
    }
    
    /// Start background location updates (for continuous map tracking)
    public func startBackgroundLocationUpdates() {
        guard locationService.authorizationStatus == .authorizedAlways else {
            // Request Always authorization
            locationService.requestAlwaysAuthorization()
            return
        }
        
        locationService.startBackgroundLocationUpdates()
    }
    
    /// Stop background location updates
    public func stopBackgroundLocationUpdates() {
        locationService.stopBackgroundLocationUpdates()
    }
    
    /// Request current location once
    public func requestCurrentLocation() async {
        // Check if we're in cooldown period after max retries
        if locationRetryCount >= maxLocationRetries,
           let lastFailure = lastLocationFailureTime,
           Date().timeIntervalSince(lastFailure) < retryCooldownSeconds {
            print("[DiscoveryViewModel] In cooldown period, skipping location request")
            return
        }
        
        // Prevent duplicate handling
        isRequestingLocation = true
        defer { isRequestingLocation = false }
        
        do {
            print("[DiscoveryViewModel] Requesting current location...")
            let location = try await locationService.requestCurrentLocation()
            print("[DiscoveryViewModel] Got location: \(location.coordinate.latitude), \(location.coordinate.longitude)")
            self.userLocation = location
            self.mapRegionCenter = location
            self.locationRetryCount = 0 // Reset retry count on success
            self.lastLocationFailureTime = nil
            updateNearbyPerformances()
        } catch let error as LocationError {
            print("[DiscoveryViewModel] Location error: \(error)")
            self.locationError = error
            handleLocationError(error)
        } catch {
            print("[DiscoveryViewModel] Unexpected error: \(error.localizedDescription)")
            self.errorMessage = error.localizedDescription
            self.showError = true
        }
    }
    
    /// Center map on user's current location
    public func centerOnUserLocation() {
        // Reset retry state on explicit user action
        locationRetryCount = 0
        lastLocationFailureTime = nil
        
        if let location = userLocation {
            mapRegionCenter = location
        } else {
            // Request location if not available
            Task {
                await requestCurrentLocation()
            }
        }
    }
    
    /// Open app settings (for when location permission is denied)
    public func openLocationSettings() {
        LocationService.openAppSettings()
    }
    
    // MARK: - Location Error Handling
    
    private func handleLocationError(_ error: LocationError) {
        switch error {
        case .authorizationDenied, .authorizationRestricted:
            showLocationPermissionView = true
            locationRetryCount = 0
            lastLocationFailureTime = nil
        case .servicesDisabled:
            errorMessage = error.errorDescription
            showError = true
            locationRetryCount = 0
            lastLocationFailureTime = nil
        case .locationUnknown, .locationUnavailable, .timeout:
            // Retry with limit
            if locationRetryCount < maxLocationRetries {
                locationRetryCount += 1
                print("[DiscoveryViewModel] Location error, retrying (\(locationRetryCount)/\(maxLocationRetries))...")
                Task {
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    await requestCurrentLocation()
                }
            } else {
                print("[DiscoveryViewModel] Max location retries reached, entering cooldown")
                lastLocationFailureTime = Date() // Start cooldown period
                // Don't reset locationRetryCount - let cooldown handle it
                errorMessage = "Unable to get your location. Please try again later."
                showError = true
            }
        default:
            errorMessage = error.errorDescription
            showError = true
            locationRetryCount = 0
            lastLocationFailureTime = nil
        }
    }
    
    // MARK: - Performance Filtering
    
    /// Update nearby performances based on user location and search radius
    private func updateNearbyPerformances() {
        guard let userLoc = userLocation else {
            nearbyPerformances = livePerformances
            return
        }
        
        // Filter and sort performances by distance
        nearbyPerformances = livePerformances
            .map { performance -> (Performance, Double) in
                let distance = userLoc.distance(from: performance.location)
                return (performance, distance)
            }
            .filter { $0.1 <= searchRadius }
            .sorted { $0.1 < $1.1 }
            .map { performance, distance in
                var updatedPerformance = performance
                updatedPerformance.distance = distance / 1000 // Convert to km
                return updatedPerformance
            }
    }
    
    /// Calculate distance from user to a performance
    public func distanceToPerformance(_ performance: Performance) -> Double? {
        guard let userLoc = userLocation else { return nil }
        return userLoc.distance(from: performance.location) / 1000 // km
    }
    
    /// Check if a performance is within the search radius
    public func isPerformanceNearby(_ performance: Performance) -> Bool {
        guard let userLoc = userLocation else { return true }
        return locationService.isLocation(performance.location, withinRadius: searchRadius, of: userLoc)
    }
    
    /// Set the search radius for nearby performances
    public func setSearchRadius(_ radiusKm: Double) {
        searchRadius = radiusKm * 1000 // Convert to meters
        updateNearbyPerformances()
    }
    
    // MARK: - Data Loading (Firebase)
    
    public func loadData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            // Load Firebase data first (don't block on location)
            async let performancesTask = loadLivePerformances()
            async let followingTask = loadFollowingArtists()
            
            // Start location request in parallel (fire and forget - don't block data loading)
            if locationService.hasRequiredAuthorization {
                Task {
                    await requestCurrentLocation()
                }
            }
            
            // Wait for Firebase data to complete
            let (_, _) = try await (performancesTask, followingTask)
            
            // Setup real-time listener for live performances
            setupLivePerformancesListener()
            
            // Update nearby performances based on location (if available)
            updateNearbyPerformances()
            
        } catch {
            errorMessage = "Failed to load data: \(error.localizedDescription)"
            showError = true
        }
        
        isLoading = false
    }
    
    public func refreshData() async {
        await loadData()
    }
    
    private func loadLivePerformances() async throws {
        let performances = try await firestoreService.getLivePerformances()
        
        await MainActor.run {
            self.livePerformances = performances
            self.featuredPerformance = performances.first
            // Update filtered performances based on current search query
            self.filterPerformances(with: self.searchQuery)
        }
    }
    
    private func loadFollowingArtists() async throws {
        guard let currentUser = ServiceContainer.shared.currentUser else { return }
        
        let following = try await firestoreService.getFollowing(userId: currentUser.id)
        
        await MainActor.run {
            self.followingArtists = following
            self.followingCount = following.count
        }
    }
    
    private func setupLivePerformancesListener() {
        // Remove existing listener
        livePerformancesListener?.remove()
        
        // Setup new real-time listener
        livePerformancesListener = firestoreService.listenToLivePerformances { [weak self] performances in
            Task { @MainActor in
                self?.livePerformances = performances
                self?.featuredPerformance = performances.first
                self?.updateNearbyPerformances()
                // Update filtered performances based on current search query
                if let query = self?.searchQuery {
                    self?.filterPerformances(with: query)
                }
            }
        }
    }
    
    // MARK: - Actions
    
    public func findNearbyPerformers() {
        print("[DiscoveryViewModel] Navigating to map view...")
        
        // Ensure location is enabled
        if !isLocationEnabled {
            showLocationPermissionView = true
        }
    }
    
    public func viewOnMap(_ performance: Performance) {
        // Center map on performance location
        mapRegionCenter = performance.location
        print("[DiscoveryViewModel] Viewing performance on map: \(performance.title)")
    }
    
    public func viewAllFollowing() {
        print("[DiscoveryViewModel] Navigating to all following...")
    }
    
    public func selectArtist(_ artist: User) {
        print("[DiscoveryViewModel] Selected artist: \(artist.displayName)")
    }
    
    public func toggleFollow(_ artist: User) async {
        guard let currentUser = ServiceContainer.shared.currentUser else { return }
        
        do {
            let isCurrentlyFollowing = followingArtists.contains { $0.id == artist.id }
            
            if isCurrentlyFollowing {
                try await firestoreService.unfollowPerformer(followerId: currentUser.id, performerId: artist.id)
                followingArtists.removeAll { $0.id == artist.id }
            } else {
                try await firestoreService.followPerformer(followerId: currentUser.id, performerId: artist.id)
                followingArtists.append(artist)
            }
            
            followingCount = followingArtists.count
        } catch {
            errorMessage = "Failed to update follow status"
            showError = true
        }
    }
    
    public func isFollowing(_ artist: User) -> Bool {
        followingArtists.contains { $0.id == artist.id }
    }
}

// MARK: - Location Permission State Helper

extension DiscoveryViewModel {
    /// Whether location permission needs to be requested
    var needsLocationPermission: Bool {
        return locationAuthorizationStatus == .notDetermined
    }
    
    /// Whether location permission was denied
    var locationPermissionDenied: Bool {
        return locationAuthorizationStatus == .denied || locationAuthorizationStatus == .restricted
    }
    
    /// Whether background location is available
    var hasBackgroundLocationAccess: Bool {
        return locationAuthorizationStatus == .authorizedAlways
    }
    
    /// Human-readable location status text
    var locationStatusText: String {
        switch locationAuthorizationStatus {
        case .notDetermined:
            return "Location permission needed"
        case .restricted:
            return "Location restricted"
        case .denied:
            return "Location denied - tap to enable"
        case .authorizedWhenInUse:
            return "Location enabled"
        case .authorizedAlways:
            return "Location always enabled"
        @unknown default:
            return "Unknown"
        }
    }
}
