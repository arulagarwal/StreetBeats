//
//  PerformerViewModel.swift
//  StreetBeats
//
//  ViewModel for Performer Features - uses Firebase
//  Handles Home, Profile, Stats, and Go Live functionality
//  Integrates location services for GoLive
//

import Foundation
import Combine
import CoreLocation
import FirebaseFirestore

@MainActor
public class PerformerViewModel: ObservableObject {
    // MARK: - Published Properties
    
    // Common
    @Published public var isLoading = false
    @Published public var errorMessage: String?
    @Published public var showError = false
    
    // MARK: - Home Screen Properties
    @Published public var userName = ""
    @Published public var canGoLive = true
    @Published public var thisWeekRevenue: Double = 0
    @Published public var allTimeRevenue: Double = 0
    @Published public var thisWeekChange: Double = 0
    @Published public var followersCount: Int = 0
    @Published public var showsCount: Int = 0
    @Published public var rating: Double = 0
    @Published public var recentPerformances: [Performance] = []
    
    // MARK: - Profile Properties
    @Published public var displayName: String = ""
    @Published public var username: String = ""
    @Published public var bio: String = ""
    @Published public var profileImageBase64: String? = nil
    @Published public var totalEarnings: Double = 0
    @Published public var monthlyShows: Int = 0
    @Published public var monthlyTips: Double = 0
    
    // MARK: - Stats Properties
    @Published public var totalRevenue: Double = 0
    @Published public var revenueGrowth: Double = 0
    @Published public var totalShows: Int = 0
    @Published public var showsThisMonth: Int = 0
    @Published public var topLocations: [LocationStats] = []
    @Published public var averageDuration: String = "0h 0m"
    @Published public var averageListeners: Int = 0
    @Published public var tipGrowth: Double = 0
    
    // MARK: - Go Live Properties
    @Published public var currentLocation: CLLocation?
    @Published public var currentAddress: String?
    @Published public var performanceTitle: String = ""
    @Published public var performanceDescription: String = ""
    @Published public var performanceGenre: MusicGenre = .other
    @Published public var isLoadingLocation = false {
        didSet {
            print("[PerformerViewModel] isLoadingLocation changed to: \(isLoadingLocation)")
        }
    }
    @Published public var isStartingPerformance = false
    @Published public var activePerformance: Performance?
    
    // MARK: - Location Permission Properties
    @Published public var showLocationPermissionSheet = false
    @Published public var showBackgroundLocationPrompt = false
    @Published public var locationAuthorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published public var locationError: LocationError?
    
    // MARK: - Private Properties
    private let locationService: LocationServiceProtocol
    private let firestoreService = ServiceContainer.shared.firestoreService
    private let authService = ServiceContainer.shared.authService
    private var cancellables = Set<AnyCancellable>()
    private var tipsListener: ListenerRegistration?
    
    // MARK: - Computed Properties
    
    public var canStartPerformance: Bool {
        currentLocation != nil && !isStartingPerformance && !performanceTitle.isEmpty && hasLocationPermission
    }
    
    public var hasLocationPermission: Bool {
        locationService.hasRequiredAuthorization
    }
    
    public var hasBackgroundLocationPermission: Bool {
        locationService.authorizationStatus == .authorizedAlways
    }
    
    public var needsLocationPermission: Bool {
        !locationService.isLocationServicesEnabled || !hasLocationPermission
    }
    
    public var formattedFollowers: String {
        formatNumber(followersCount)
    }
    
    public var formattedEarnings: String {
        if totalEarnings >= 1000 {
            let thousands = totalEarnings / 1000.0
            return String(format: "$%.1fK", thousands)
        }
        return String(format: "$%.0f", totalEarnings)
    }
    
    public var isLive: Bool {
        activePerformance != nil
    }
    
    // MARK: - Initialization
    
    public init() {
        self.locationService = ServiceContainer.shared.locationService
        setupUserListener()
        setupLocationBindings()
        checkLocationAuthorization()
    }
    
    deinit {
        tipsListener?.remove()
    }
    
    // MARK: - Setup
    
    private func setupUserListener() {
        authService.currentUserPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] user in
                if let user = user, user.role == .musician {
                    self?.updateFromUser(user)
                    Task {
                        await self?.loadHomeData()
                    }
                }
            }
            .store(in: &cancellables)
    }
    
    private func updateFromUser(_ user: User) {
        userName = user.displayName.components(separatedBy: " ").first ?? user.displayName
        displayName = user.displayName
        username = user.stageName ?? "@\(user.displayName.lowercased().replacingOccurrences(of: " ", with: ""))"
        bio = user.bio ?? ""
        profileImageBase64 = user.profileImageBase64
        totalEarnings = user.totalEarnings ?? 0
        allTimeRevenue = user.totalEarnings ?? 0
        followersCount = user.followerCount ?? 0
        performanceGenre = user.genre ?? .other
    }
    
    // MARK: - Location Setup
    
    private func setupLocationBindings() {
        // Subscribe to location updates
        locationService.locationPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] location in
                print("[PerformerViewModel] Received location: \(location.coordinate.latitude), \(location.coordinate.longitude)")
                self?.currentLocation = location
                self?.isLoadingLocation = false  // Always clear loading when we get a location
            }
            .store(in: &cancellables)
        
        // Subscribe to address updates
        locationService.addressPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] address in
                print("[PerformerViewModel] Received address: \(address ?? "nil")")
                self?.currentAddress = address
                // Also clear loading when we get an address (belt and suspenders)
                if address != nil {
                    self?.isLoadingLocation = false
                }
            }
            .store(in: &cancellables)
        
        // Subscribe to authorization changes
        locationService.authorizationStatusPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                print("[PerformerViewModel] Authorization status changed: \(status.rawValue)")
                self?.locationAuthorizationStatus = status
                self?.handleAuthorizationChange(status)
            }
            .store(in: &cancellables)
        
        // Subscribe to location errors
        locationService.errorPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                print("[PerformerViewModel] Location error: \(error.localizedDescription)")
                self?.handleLocationError(error)
            }
            .store(in: &cancellables)
    }
    
    private func checkLocationAuthorization() {
        locationAuthorizationStatus = locationService.authorizationStatus
        
        // If we already have permission, start getting location
        if hasLocationPermission {
            requestLocation()
        }
    }
    
    private func handleAuthorizationChange(_ status: CLAuthorizationStatus) {
        switch status {
        case .authorizedWhenInUse:
            // Got basic permission, request location
            requestLocation()
            
            // Prompt for Always authorization for background updates
            if !hasBackgroundLocationPermission {
                // Delay slightly to not overwhelm the user
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                    self?.showBackgroundLocationPrompt = true
                }
            }
            
        case .authorizedAlways:
            // Got full permission
            requestLocation()
            
        case .denied, .restricted:
            // Clear location data
            currentLocation = nil
            currentAddress = nil
            isLoadingLocation = false
            
        case .notDetermined:
            // Will request when user taps Go Live
            break
            
        @unknown default:
            break
        }
    }
    
    private func handleLocationError(_ error: LocationError) {
        locationError = error
        isLoadingLocation = false
        
        // Show error if it's user-facing
        if error.isRecoverable {
            errorMessage = error.errorDescription
            showError = true
        }
    }
    
    // MARK: - Home Screen Methods
    
    public func loadHomeData() async {
        guard let userId = ServiceContainer.shared.currentUser?.id else { return }
        
        isLoading = true
        errorMessage = nil
        
        do {
            // Load recent performances (limited for display)
            let performances = try await firestoreService.getPerformances(forPerformerId: userId, limit: 10)
            recentPerformances = performances
            
            // Load ALL performances to get accurate total count
            let allPerformances = try await firestoreService.getPerformances(forPerformerId: userId, limit: 500)
            showsCount = allPerformances.count
            
            // Load ALL tips received by this performer
            let allTips = try await firestoreService.getTipsReceived(performerId: userId, limit: 500)
            
            // Calculate all-time revenue from tips
            let totalTipsReceived = allTips.reduce(0) { $0 + $1.amount }
            allTimeRevenue = totalTipsReceived
            totalEarnings = totalTipsReceived
            
            // Calculate this week's revenue from tips
            let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
            let thisWeekTips = allTips.filter { $0.timestamp >= weekAgo }
            thisWeekRevenue = thisWeekTips.reduce(0) { $0 + $1.amount }
            
            // Calculate monthly tips
            let monthAgo = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
            let thisMonthTips = allTips.filter { $0.timestamp >= monthAgo }
            monthlyTips = thisMonthTips.reduce(0) { $0 + $1.amount }
            
            // Update performance totalTips from actual tip data
            for i in 0..<recentPerformances.count {
                if let perfId = recentPerformances[i].id as String? {
                    let perfTips = allTips.filter { $0.performanceId == perfId }
                    let perfTotalTips = perfTips.reduce(0) { $0 + $1.amount }
                    // Create updated performance with correct tips
                    let updatedPerf = recentPerformances[i]
                    recentPerformances[i] = Performance(
                        id: updatedPerf.id,
                        performerId: updatedPerf.performerId,
                        performerName: updatedPerf.performerName,
                        performerProfileImageBase64: updatedPerf.performerProfileImageBase64,
                        title: updatedPerf.title,
                        description: updatedPerf.description,
                        genre: updatedPerf.genre,
                        location: updatedPerf.location,
                        address: updatedPerf.address,
                        startTime: updatedPerf.startTime,
                        endTime: updatedPerf.endTime,
                        isLive: updatedPerf.isLive,
                        viewerCount: updatedPerf.viewerCount,
                        totalTips: perfTotalTips > 0 ? perfTotalTips : updatedPerf.totalTips,
                        distance: updatedPerf.distance,
                        createdAt: updatedPerf.createdAt,
                        updatedAt: updatedPerf.updatedAt
                    )
                }
            }
            
            // Check for active performance
            activePerformance = try await firestoreService.getActivePerformance(forPerformerId: userId)
            canGoLive = activePerformance == nil
            
            // Setup real-time tips listener
            setupTipsListener(userId: userId)
            
            print("[PerformerViewModel] Loaded \(allTips.count) tips, total: $\(totalTipsReceived), this week: $\(thisWeekRevenue)")
            
        } catch {
            errorMessage = "Failed to load data: \(error.localizedDescription)"
            showError = true
            print("[PerformerViewModel] Error loading home data: \(error)")
        }
        
        isLoading = false
    }
    
    private func setupTipsListener(userId: String) {
        tipsListener?.remove()
        tipsListener = firestoreService.listenToTips(performerId: userId) { [weak self] tips in
            Task { @MainActor in
                guard let self = self else { return }
                
                // Update all tip-related stats when new tips come in
                let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
                let monthAgo = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
                
                // Calculate totals
                let totalTipsReceived = tips.reduce(0) { $0 + $1.amount }
                let thisWeekTips = tips.filter { $0.timestamp >= weekAgo }
                let thisMonthTips = tips.filter { $0.timestamp >= monthAgo }
                
                self.allTimeRevenue = totalTipsReceived
                self.totalEarnings = totalTipsReceived
                self.thisWeekRevenue = thisWeekTips.reduce(0) { $0 + $1.amount }
                self.monthlyTips = thisMonthTips.reduce(0) { $0 + $1.amount }
                
                print("[PerformerViewModel] Tips updated via listener: $\(totalTipsReceived) total")
            }
        }
    }
    
    public func refreshHomeData() async {
        await loadHomeData()
    }
    
    public func viewAllPerformances() {
        print("[PerformerViewModel] Navigating to all performances...")
    }
    
    public func selectPerformance(_ performance: Performance) {
        print("[PerformerViewModel] Selected performance: \(performance.title)")
    }
    
    // MARK: - Profile Methods
    
    public func loadProfile() async {
        guard let userId = ServiceContainer.shared.currentUser?.id else { return }
        
        isLoading = true
        
        do {
            if let user = try await firestoreService.getUser(id: userId) {
                updateFromUser(user)
            }
        } catch {
            errorMessage = "Failed to load profile"
            showError = true
        }
        
        isLoading = false
    }
    
    public func refreshProfile() async {
        await loadProfile()
    }
    
    public func updateProfile(displayName: String, stageName: String, bio: String, genre: MusicGenre) async -> Bool {
        guard let userId = ServiceContainer.shared.currentUser?.id else { return false }
        
        isLoading = true
        
        do {
            try await firestoreService.updateUserFields(userId: userId, fields: [
                "displayName": displayName,
                "stageName": stageName,
                "bio": bio,
                "genre": genre.rawValue
            ])
            
            self.displayName = displayName
            self.username = stageName
            self.bio = bio
            self.performanceGenre = genre
            
            isLoading = false
            return true
        } catch {
            errorMessage = "Failed to update profile"
            showError = true
            isLoading = false
            return false
        }
    }
    
    public func updateProfileImage(_ image: UIImage) async -> Bool {
        guard let userId = ServiceContainer.shared.currentUser?.id else { return false }
        
        isLoading = true
        
        do {
            try await firestoreService.updateProfileImage(userId: userId, image: image)
            
            // Update local state
            if let base64 = ImageHelper.compressAndEncode(image: image) {
                self.profileImageBase64 = base64
            }
            
            isLoading = false
            return true
        } catch {
            errorMessage = "Failed to update profile image"
            showError = true
            isLoading = false
            return false
        }
    }
    
    // MARK: - Stats Methods
    
    public func loadStatsData() async {
        guard let userId = ServiceContainer.shared.currentUser?.id else { return }
        
        isLoading = true
        
        do {
            // Load all performances for stats
            let performances = try await firestoreService.getPerformances(forPerformerId: userId, limit: 100)
            
            totalShows = performances.count
            totalRevenue = performances.reduce(0) { $0 + $1.totalTips }
            
            // Calculate monthly stats
            let monthAgo = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
            let monthlyPerformances = performances.filter { $0.startTime >= monthAgo }
            showsThisMonth = monthlyPerformances.count
            monthlyTips = monthlyPerformances.reduce(0) { $0 + $1.totalTips }
            
            // Calculate average listeners
            if !performances.isEmpty {
                averageListeners = performances.reduce(0) { $0 + $1.viewerCount } / performances.count
            }
            
            // Group by location for top locations
            var locationGroups: [String: (count: Int, earnings: Double, location: CLLocation)] = [:]
            for perf in performances {
                let address = perf.address ?? "Unknown"
                if let existing = locationGroups[address] {
                    locationGroups[address] = (existing.count + 1, existing.earnings + perf.totalTips, perf.location)
                } else {
                    locationGroups[address] = (1, perf.totalTips, perf.location)
                }
            }
            
            topLocations = locationGroups.map { (address, data) in
                LocationStats(
                    id: address,
                    name: address,
                    performanceCount: data.count,
                    totalEarnings: data.earnings,
                    location: data.location
                )
            }
            .sorted { $0.totalEarnings > $1.totalEarnings }
            .prefix(5)
            .map { $0 }
            
        } catch {
            errorMessage = "Failed to load stats"
            showError = true
        }
        
        isLoading = false
    }
    
    public func refreshStatsData() async {
        await loadStatsData()
    }
    
    // MARK: - Go Live Location Methods
    
    /// Request location permission and current location for GoLive
    public func requestLocationForGoLive() async -> Bool {
        // Check if we need permission
        if needsLocationPermission {
            // Request permission through the service
            let authorized = await locationService.requestGoLiveAuthorization()
            
            if !authorized {
                showLocationPermissionSheet = true
                return false
            }
        }
        
        // Now get the current location
        isLoadingLocation = true
        
        do {
            let location = try await locationService.requestCurrentLocation()
            currentLocation = location
            
            // Reverse geocode to get address
            let address = try await locationService.reverseGeocode(location)
            currentAddress = address
            
            isLoadingLocation = false
            return true
        } catch let error as LocationError {
            handleLocationError(error)
            return false
        } catch {
            errorMessage = "Unable to get your location. Please try again."
            showError = true
            isLoadingLocation = false
            return false
        }
    }
    
    /// Request current location (assumes permission already granted)
    public func requestLocation() {
        guard hasLocationPermission else {
            showLocationPermissionSheet = true
            return
        }
        
        // Don't set loading if we already have a location
        if currentLocation == nil {
            isLoadingLocation = true
        }
        
        locationService.startUpdatingLocation()
        
        // Auto-stop after getting location (will restart for GoLive)
        Task {
            try? await Task.sleep(nanoseconds: 5_000_000_000) // 5 second timeout
            if isLoadingLocation && currentLocation == nil {
                isLoadingLocation = false
                errorMessage = "Unable to get your location. Please try again."
                showError = true
            }
        }
    }
    
    /// Open location picker/change location
    public func changeLocation() {
        print("[PerformerViewModel] Opening location picker...")
        // In a full implementation, this would open a map picker
        // For now, just refresh the current location
        requestLocation()
    }
    
    /// Request background location authorization
    public func requestBackgroundLocation() {
        locationService.requestAlwaysAuthorization()
    }
    
    // MARK: - Go Live Performance Methods
    
    /// Start a GoLive performance
    public func startPerformance() async -> Bool {
        guard let user = ServiceContainer.shared.currentUser,
              let location = currentLocation,
              canStartPerformance else {
            if needsLocationPermission {
                showLocationPermissionSheet = true
            } else {
                errorMessage = "Unable to start performance. Please check your location and title."
                showError = true
            }
            return false
        }
        
        isStartingPerformance = true
        
        do {
            // Start background location updates for the session
            if hasBackgroundLocationPermission {
                locationService.startBackgroundLocationUpdates()
            } else {
                // Continue with foreground-only location
                locationService.startUpdatingLocation()
            }
            
            let performance = Performance(
                id: UUID().uuidString,
                performerId: user.id,
                performerName: user.stageName ?? user.displayName,
                performerProfileImageBase64: user.profileImageBase64,
                title: performanceTitle,
                description: performanceDescription.isEmpty ? nil : performanceDescription,
                genre: performanceGenre,
                location: location,
                address: currentAddress?.replacingOccurrences(of: "\n", with: ", "),
                startTime: Date(),
                endTime: nil,
                isLive: true,
                viewerCount: 0,
                totalTips: 0,
                distance: nil
            )
            
            let performanceId = try await firestoreService.createPerformance(performance)
            
            // Fetch the created performance
            activePerformance = try await firestoreService.getPerformance(id: performanceId)
            canGoLive = false
            
            print("[PerformerViewModel] Started performance at: \(currentAddress ?? "Unknown")")
            print("[PerformerViewModel] Background location: \(hasBackgroundLocationPermission ? "Enabled" : "Disabled")")
            
            isStartingPerformance = false
            return true
            
        } catch {
            errorMessage = "Failed to start performance: \(error.localizedDescription)"
            showError = true
            isStartingPerformance = false
            return false
        }
    }
    
    /// End the current GoLive performance
    public func endPerformance() async -> Bool {
        guard let performance = activePerformance else { return false }
        
        isLoading = true
        
        // Stop location updates
        if hasBackgroundLocationPermission {
            locationService.stopBackgroundLocationUpdates()
        } else {
            locationService.stopUpdatingLocation()
        }
        
        do {
            try await firestoreService.endPerformance(id: performance.id)
            activePerformance = nil
            canGoLive = true
            
            // Clear form
            performanceTitle = ""
            performanceDescription = ""
            
            // Reload data
            await loadHomeData()
            
            isLoading = false
            return true
        } catch {
            errorMessage = "Failed to end performance"
            showError = true
            isLoading = false
            return false
        }
    }
    
    // MARK: - Helper Methods
    
    private func formatNumber(_ number: Int) -> String {
        if number >= 1000 {
            let thousands = Double(number) / 1000.0
            return String(format: "%.1fK", thousands)
        }
        return "\(number)"
    }
}

// MARK: - Location Stats Model

public struct LocationStats: Identifiable, Equatable {
    public let id: String
    public let name: String
    public let performanceCount: Int
    public let totalEarnings: Double
    public let location: CLLocation
    
    public static func == (lhs: LocationStats, rhs: LocationStats) -> Bool {
        return lhs.id == rhs.id
    }
}
