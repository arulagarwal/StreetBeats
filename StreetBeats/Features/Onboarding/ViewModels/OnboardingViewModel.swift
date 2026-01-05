//
//  OnboardingViewModel.swift
//  StreetBeats
//
//  View model for musician profile onboarding
//

import SwiftUI
import Combine

// MARK: - Onboarding View Model
class OnboardingViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var musicianProfile: MusicianProfile?
    @Published var isOnboardingComplete = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // MARK: - Data
    let musicGenres = [
        "Rock", "Jazz", "Pop", "Classical", 
        "Hip Hop", "Electronic", "Country", "R&B",
        "Folk", "Blues", "Indie", "Reggae",
        "Metal", "Latin", "Soul", "Funk"
    ]
    
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    init() {
        checkOnboardingStatus()
    }
    
    // MARK: - Public Methods
    
    func completeProfile(stageName: String, bio: String, genre: String, image: UIImage?) {
        // Validate inputs
        guard validateProfile(stageName: stageName, bio: bio, genre: genre) else {
            errorMessage = "Please fill in all required fields"
            return
        }
        
        isLoading = true
        
        // Create profile
        let profile = MusicianProfile(
            id: UUID().uuidString,
            stageName: stageName,
            bio: bio,
            genre: genre,
            profileImage: image,
            followers: 0,
            totalPerformances: 0,
            totalEarnings: 0.0,
            rating: 0.0,
            joinDate: Date(),
            isVerified: false
        )
        
        // Simulate saving profile (in real app, this would be an API call)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.musicianProfile = profile
            self?.saveProfileLocally(profile)
            self?.isLoading = false
            self?.completeOnboarding()
            print("Profile created for: \(stageName)")
        }
    }
    
    func completeOnboarding() {
        isOnboardingComplete = true
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        print("Onboarding completed!")
    }
    
    func resetOnboarding() {
        musicianProfile = nil
        isOnboardingComplete = false
        UserDefaults.standard.removeObject(forKey: "hasCompletedOnboarding")
        UserDefaults.standard.removeObject(forKey: "savedProfile")
        print("Onboarding reset")
    }
    
    // MARK: - Private Methods
    
    private func checkOnboardingStatus() {
        // Check if user has completed onboarding
        let hasCompletedBefore = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        
        if hasCompletedBefore {
            // Load saved profile
            loadSavedProfile()
            isOnboardingComplete = true
        }
    }
    
    private func loadSavedProfile() {
        // In a real app, this would load from backend
        // For now, load from UserDefaults or use dummy data
        
        if let profileData = UserDefaults.standard.data(forKey: "savedProfile"),
           let profile = try? JSONDecoder().decode(MusicianProfile.self, from: profileData) {
            musicianProfile = profile
        } else {
            // Load dummy profile for testing
            musicianProfile = MusicianProfile(
                id: "musician123",
                stageName: "Sarah Martinez",
                bio: "Acoustic guitar & vocals. Love connecting with people through music and bringing soulful vibes to the streets.",
                genre: "Folk",
                profileImage: nil,
                followers: 2400,
                totalPerformances: 47,
                totalEarnings: 1250.00,
                rating: 4.8,
                joinDate: Date().addingTimeInterval(-30*24*60*60), // 30 days ago
                isVerified: true
            )
        }
    }
    
    private func saveProfileLocally(_ profile: MusicianProfile) {
        // Save profile to UserDefaults (in real app, this would be saved to backend)
        if let encoded = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(encoded, forKey: "savedProfile")
        }
    }
    
    private func validateProfile(stageName: String, bio: String, genre: String) -> Bool {
        return !stageName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !bio.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !genre.isEmpty &&
               stageName.count >= 2 &&
               stageName.count <= 50 &&
               bio.count >= 10 &&
               bio.count <= 500
    }
}

// MARK: - Musician Profile Model
struct MusicianProfile: Codable {
    let id: String
    let stageName: String
    let bio: String
    let genre: String
    var profileImageData: Data? // Store as Data for Codable
    let followers: Int
    let totalPerformances: Int
    let totalEarnings: Double
    let rating: Double
    let joinDate: Date
    let isVerified: Bool
    
    // Computed property for UIImage (not stored)
    var profileImage: UIImage? {
        get {
            if let data = profileImageData {
                return UIImage(data: data)
            }
            return nil
        }
        set {
            profileImageData = newValue?.jpegData(compressionQuality: 0.8)
        }
    }
    
    // Custom initializer to handle UIImage
    init(id: String, stageName: String, bio: String, genre: String, 
         profileImage: UIImage?, followers: Int, totalPerformances: Int, 
         totalEarnings: Double, rating: Double, joinDate: Date, isVerified: Bool) {
        self.id = id
        self.stageName = stageName
        self.bio = bio
        self.genre = genre
        self.profileImageData = profileImage?.jpegData(compressionQuality: 0.8)
        self.followers = followers
        self.totalPerformances = totalPerformances
        self.totalEarnings = totalEarnings
        self.rating = rating
        self.joinDate = joinDate
        self.isVerified = isVerified
    }
    
    var formattedEarnings: String {
        String(format: "$%.2f", totalEarnings)
    }
    
    var formattedRating: String {
        String(format: "%.1f", rating)
    }
    
    var membershipDuration: String {
        let days = Calendar.current.dateComponents([.day], from: joinDate, to: Date()).day ?? 0
        if days < 30 {
            return "\(days) days"
        } else if days < 365 {
            let months = days / 30
            return "\(months) month\(months == 1 ? "" : "s")"
        } else {
            let years = days / 365
            return "\(years) year\(years == 1 ? "" : "s")"
        }
    }
    
    var formattedFollowers: String {
        if followers >= 1000 {
            return String(format: "%.1fK", Double(followers) / 1000.0)
        }
        return "\(followers)"
    }
}

// MARK: - Validation Extensions
extension OnboardingViewModel {
    var isStageNameValid: Bool {
        guard let profile = musicianProfile else { return true }
        return profile.stageName.count >= 2 && profile.stageName.count <= 50
    }
    
    var isBioValid: Bool {
        guard let profile = musicianProfile else { return true }
        return profile.bio.count >= 10 && profile.bio.count <= 500
    }
    
    var remainingBioCharacters: Int {
        guard let profile = musicianProfile else { return 500 }
        return 500 - profile.bio.count
    }
}
