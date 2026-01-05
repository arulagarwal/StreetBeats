//
//  ProfileViewModel.swift
//  StreetBeats
//
//  View model for profile-related functionality - Connected to Firebase
//

import SwiftUI
import Combine

@MainActor
class ProfileViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var performerProfile: PerformerProfile?
    @Published var listenerProfile: ListenerProfile?
    @Published var followingArtists: [Artist] = []
    @Published var favoriteArtists: [Artist] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var activePerformance: Performance?  // Track active performance status
    
    // MARK: - Services
    private let authService = ServiceContainer.shared.authService
    private let firestoreService = ServiceContainer.shared.firestoreService
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Data
    let musicGenres = [
        "Rock", "Jazz", "Pop", "Classical", 
        "Hip Hop", "Electronic", "Country", "R&B",
        "Folk", "Blues", "Indie", "Reggae",
        "Metal", "Latin", "Soul", "Funk"
    ]
    
    // MARK: - Initialization
    init() {
        // Don't load dummy data - wait for explicit load calls
    }
    
    // MARK: - Public Methods
    
    func loadPerformerProfile() {
        guard let currentUser = AppState.shared.currentUser else {
            print("[ProfileViewModel] No current user found")
            return
        }
        
        print("[ProfileViewModel] Loading performer profile for: \(currentUser.displayName)")
        isLoading = true
        
        // Convert User to PerformerProfile with initial values
        performerProfile = PerformerProfile(
            id: currentUser.id,
            name: currentUser.displayName,
            username: currentUser.stageName ?? currentUser.displayName.lowercased().replacingOccurrences(of: " ", with: ""),
            bio: currentUser.bio ?? "Street performer sharing music with the world.",
            genre: currentUser.genre?.rawValue ?? "Other",
            instrument: "Various",
            profileImage: currentUser.profileImage,
            followers: currentUser.followerCount ?? 0,
            shows: 0,
            tipsReceived: "$0",
            rating: 4.8,
            monthlyShows: 0,
            monthlyEarnings: 0,
            isLive: false,
            currentLocation: nil
        )
        
        // Load performance stats and tips from Firebase
        Task {
            await loadPerformerStats(userId: currentUser.id)
            await loadTipsReceived(userId: currentUser.id)
            await loadActivePerformance(userId: currentUser.id)
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
    
    private func loadActivePerformance(userId: String) async {
        do {
            let performance = try await firestoreService.getActivePerformance(forPerformerId: userId)
            await MainActor.run {
                self.activePerformance = performance
                print("[ProfileViewModel] Active performance: \(performance?.id ?? "none")")
            }
        } catch {
            print("[ProfileViewModel] Error loading active performance: \(error)")
        }
    }
    
    private func loadTipsReceived(userId: String) async {
        do {
            let tips = try await firestoreService.getTipsReceived(performerId: userId, limit: 500)
            let totalTipsReceived = tips.reduce(0) { $0 + $1.amount }
            
            // Calculate monthly tips (last 30 days)
            let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
            let monthlyTips = tips.filter { $0.timestamp >= thirtyDaysAgo }
            let monthlyEarnings = monthlyTips.reduce(0) { $0 + $1.amount }
            
            await MainActor.run {
                if var profile = self.performerProfile {
                    self.performerProfile = PerformerProfile(
                        id: profile.id,
                        name: profile.name,
                        username: profile.username,
                        bio: profile.bio,
                        genre: profile.genre,
                        instrument: profile.instrument,
                        profileImage: profile.profileImage,
                        followers: profile.followers,
                        shows: profile.shows,
                        tipsReceived: self.formatCurrency(totalTipsReceived),
                        rating: profile.rating,
                        monthlyShows: profile.monthlyShows,
                        monthlyEarnings: monthlyEarnings,
                        isLive: profile.isLive,
                        currentLocation: profile.currentLocation
                    )
                }
                print("[ProfileViewModel] Loaded tips received: $\(totalTipsReceived), monthly: $\(monthlyEarnings)")
            }
        } catch {
            print("[ProfileViewModel] Error loading tips received: \(error)")
        }
    }
    
    func loadListenerProfile() {
        guard let currentUser = AppState.shared.currentUser else {
            print("[ProfileViewModel] No current user found")
            return
        }
        
        print("[ProfileViewModel] Loading listener profile for: \(currentUser.displayName)")
        isLoading = true
        
        // Convert User to ListenerProfile with initial values
        listenerProfile = ListenerProfile(
            id: currentUser.id,
            name: currentUser.displayName,
            username: currentUser.displayName.lowercased().replacingOccurrences(of: " ", with: ""),
            bio: currentUser.bio ?? "Music lover exploring local street performances.",
            profileImage: currentUser.profileImage,
            followingCount: currentUser.following?.count ?? 0,
            showsAttended: 0,
            totalTipsGiven: 0,
            favoriteGenres: currentUser.favoriteGenres?.map { $0.rawValue } ?? []
        )
        
        // Load following artists and tips given
        Task {
            await loadFollowingArtistsFromFirebase()
            await loadTipsGiven(userId: currentUser.id)
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
    
    private func loadTipsGiven(userId: String) async {
        do {
            let tips = try await firestoreService.getTipsSent(senderId: userId, limit: 100)
            let totalTipsGiven = tips.reduce(0) { $0 + $1.amount }
            
            await MainActor.run {
                if var listener = self.listenerProfile {
                    self.listenerProfile = ListenerProfile(
                        id: listener.id,
                        name: listener.name,
                        username: listener.username,
                        bio: listener.bio,
                        profileImage: listener.profileImage,
                        followingCount: listener.followingCount,
                        showsAttended: listener.showsAttended,
                        totalTipsGiven: Int(totalTipsGiven),
                        favoriteGenres: listener.favoriteGenres
                    )
                }
                print("[ProfileViewModel] Loaded tips given: $\(totalTipsGiven)")
            }
        } catch {
            print("[ProfileViewModel] Error loading tips given: \(error)")
        }
    }
    
    private func loadPerformerStats(userId: String) async {
        do {
            let performances = try await firestoreService.getPerformances(for: userId)
            let totalShows = performances.count
            
            // Calculate monthly stats (last 30 days)
            let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
            let monthlyPerformances = performances.filter { $0.startTime >= thirtyDaysAgo }
            let monthlyShows = monthlyPerformances.count
            
            await MainActor.run {
                if var profile = self.performerProfile {
                    self.performerProfile = PerformerProfile(
                        id: profile.id,
                        name: profile.name,
                        username: profile.username,
                        bio: profile.bio,
                        genre: profile.genre,
                        instrument: profile.instrument,
                        profileImage: profile.profileImage,
                        followers: profile.followers,
                        shows: totalShows,
                        tipsReceived: profile.tipsReceived,
                        rating: profile.rating,
                        monthlyShows: monthlyShows,
                        monthlyEarnings: profile.monthlyEarnings,
                        isLive: profile.isLive,
                        currentLocation: profile.currentLocation
                    )
                }
            }
        } catch {
            print("[ProfileViewModel] Error loading performer stats: \(error)")
        }
    }
    
    private func loadFollowingArtistsFromFirebase() async {
        guard let currentUser = AppState.shared.currentUser else { return }
        
        do {
            let performers = try await firestoreService.getFollowedPerformers(for: currentUser.id)
            
            await MainActor.run {
                self.followingArtists = performers.map { performer in
                    Artist(
                        id: performer.id,
                        name: performer.stageName ?? performer.displayName,
                        genre: performer.genre?.rawValue ?? "Other",
                        instrument: "Various",
                        bio: performer.bio ?? "",
                        profileImageBase64: performer.profileImageBase64,
                        followersCount: performer.followerCount ?? 0,
                        showsCount: 0,
                        tipsReceived: self.formatCurrency(performer.totalEarnings ?? 0),
                        isLive: false, // TODO: Check live status
                        currentLocation: nil
                    )
                }
                
                // Take first 2-3 as favorites
                self.favoriteArtists = Array(self.followingArtists.prefix(3))
                
                // Update listener profile following count
                if var listener = self.listenerProfile {
                    self.listenerProfile = ListenerProfile(
                        id: listener.id,
                        name: listener.name,
                        username: listener.username,
                        bio: listener.bio,
                        profileImage: listener.profileImage,
                        followingCount: self.followingArtists.count,
                        showsAttended: listener.showsAttended,
                        totalTipsGiven: listener.totalTipsGiven,
                        favoriteGenres: listener.favoriteGenres
                    )
                }
            }
        } catch {
            print("[ProfileViewModel] Error loading following artists: \(error)")
        }
    }
    
    func loadFollowingArtists() {
        Task {
            await loadFollowingArtistsFromFirebase()
        }
    }
    
    func loadFavoriteArtists() {
        // Favorites are loaded as part of loadFollowingArtists
        favoriteArtists = Array(followingArtists.prefix(3))
    }
    
    func followArtist(_ artist: Artist) {
        guard let currentUser = AppState.shared.currentUser else { return }
        
        Task {
            do {
              try await firestoreService.followPerformer(followerId: currentUser.id, performerId: artist.id)
                
                await MainActor.run {
                  if !self.followingArtists.contains(where: { $0.id == artist.id }) {self.followingArtists.append(artist)
                    }
                }
                print("[ProfileViewModel] Following artist: \(artist.name)")
            } catch {
                print("[ProfileViewModel] Error following artist: \(error)")
            }
        }
    }
    
    func unfollowArtist(_ artist: Artist) {
        guard let currentUser = AppState.shared.currentUser else { return }
        
        Task {
            do {
              try await firestoreService.unfollowPerformer(followerId: currentUser.id, performerId: artist.id)
                
                await MainActor.run {
                    self.followingArtists.removeAll { $0.id == artist.id }
                    self.favoriteArtists.removeAll { $0.id == artist.id }
                }
                print("[ProfileViewModel] Unfollowed artist: \(artist.name)")
            } catch {
                print("[ProfileViewModel] Error unfollowing artist: \(error)")
            }
        }
    }
    
    func isFollowingArtist(_ artist: Artist) -> Bool {
        return followingArtists.contains { $0.id == artist.id }
    }
    
    // MARK: - Logout
    func logout() {
        print("[ProfileViewModel] Logging out...")
        
        Task {
            do {
                try await authService.signOut()
                
                await MainActor.run {
                    // Reset profile data
                    self.performerProfile = nil
                    self.listenerProfile = nil
                    self.followingArtists = []
                    self.favoriteArtists = []
                    
                    // Update global state
                    AppState.shared.currentUser = nil
                    NavigationCoordinator.shared.currentUserRole = nil
                    NavigationCoordinator.shared.isAuthenticated = false
                    NavigationCoordinator.shared.currentFlow = .authentication
                    NavigationCoordinator.shared.navigationPath = NavigationPath()
                    NavigationCoordinator.shared.resetTabToHome()
                    
                    print("[ProfileViewModel] Logout successful")
                }
            } catch {
                print("[ProfileViewModel] Logout error: \(error)")
                // Force logout even if Firebase fails
                await MainActor.run {
                    AppState.shared.currentUser = nil
                    NavigationCoordinator.shared.currentUserRole = nil
                    NavigationCoordinator.shared.isAuthenticated = false
                    NavigationCoordinator.shared.currentFlow = .authentication
                }
            }
        }
    }
    
    func updateProfile(name: String, username: String, bio: String, genre: String? = nil, image: UIImage? = nil) {
        guard let currentUser = AppState.shared.currentUser else { return }
        
        isLoading = true
        
        Task {
            do {
                var fields: [String: Any] = [
                    "displayName": name,
                    "stageName": username,
                    "bio": bio,
                    "updatedAt": Date()
                ]
                
                if let genre = genre {
                    fields["genre"] = genre
                }
                
                if let image = image {
                    if let base64 = ImageHelper.compressAndEncode(image: image, maxSizeKB: 500) {
                        fields["profileImageBase64"] = base64
                    }
                }
                
                try await firestoreService.updateUserFields(userId: currentUser.id, fields: fields)
                
                // Fetch the updated user from Firestore and update AppState
                if let updatedUser = try await firestoreService.getUser(id: currentUser.id) {
                    await MainActor.run {
                        // Update the global current user state
                        AppState.shared.currentUser = updatedUser
                        
                        // Reload profile view model state
                        if currentUser.role == .musician {
                            self.loadPerformerProfile()
                        } else {
                            self.loadListenerProfile()
                        }
                        self.isLoading = false
                    }
                } else {
                    await MainActor.run {
                        self.isLoading = false
                    }
                }
                
                print("[ProfileViewModel] Profile updated successfully")
            } catch {
                await MainActor.run {
                    self.errorMessage = "Failed to update profile"
                    self.isLoading = false
                }
                print("[ProfileViewModel] Error updating profile: \(error)")
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func formatCurrency(_ amount: Double) -> String {
        if amount >= 1000 {
            return String(format: "$%.1fK", amount / 1000.0)
        }
        return String(format: "$%.0f", amount)
    }
}

// MARK: - Supporting Types

struct PerformerProfile {
    let id: String
    let name: String
    let username: String
    let bio: String
    let genre: String
    let instrument: String
    let profileImage: UIImage?
    let followers: Int
    let shows: Int
    let tipsReceived: String
    let rating: Double
    let monthlyShows: Int
    let monthlyEarnings: Double
    let isLive: Bool
    let currentLocation: String?
    
    var formattedFollowers: String {
        if followers >= 1000 {
            return String(format: "%.1fK", Double(followers) / 1000.0)
        }
        return "\(followers)"
    }
    
    var formattedEarnings: String {
        return String(format: "$%.2f", monthlyEarnings)
    }
}

struct ListenerProfile {
    let id: String
    let name: String
    let username: String
    let bio: String
    let profileImage: UIImage?
    let followingCount: Int
    let showsAttended: Int
    let totalTipsGiven: Int
    let favoriteGenres: [String]
}

struct Artist: Identifiable {
    let id: String
    let name: String
    let genre: String
    let instrument: String
    let bio: String
    let profileImageBase64: String?
    let followersCount: Int
    let showsCount: Int
    let tipsReceived: String
    let isLive: Bool
    let currentLocation: String?
    
    var formatted: String {
        if followersCount >= 1000 {
            return String(format: "%.1fK", Double(followersCount) / 1000.0)
        }
        return "\(followersCount)"
    }
}

// MARK: - Number Extension for Formatting
extension Int {
    var formatted: String {
        if self >= 1000 {
            return String(format: "%.1fK", Double(self) / 1000.0)
        }
        return "\(self)"
    }
}
