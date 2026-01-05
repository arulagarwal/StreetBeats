//
//  User.swift
//  StreetBeats
//
//  Domain Model - User
//

import Foundation
import UIKit

public struct User: Codable, Identifiable, Equatable {
    public let id: String
    public var email: String
    public var displayName: String
    public var role: UserRole
    public var createdAt: Date
    public var updatedAt: Date
    
    // Profile image stored as Base64 string in Firestore
    // Max recommended size: ~500KB after compression
    public var profileImageBase64: String?
    
    // Musician-specific fields
    public var stageName: String?
    public var bio: String?
    public var genre: MusicGenre?
    public var socialLinks: SocialLinks?
    public var totalEarnings: Double?
    public var followerCount: Int?
    public var stripeAccountId: String?  // For Stripe Connect payouts
    
    // Listener-specific fields
    public var following: [String]?
    public var favoriteGenres: [MusicGenre]?
    
    public init(
        id: String,
        email: String,
        displayName: String,
        role: UserRole,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        profileImageBase64: String? = nil,
        stageName: String? = nil,
        bio: String? = nil,
        genre: MusicGenre? = nil,
        socialLinks: SocialLinks? = nil,
        totalEarnings: Double? = nil,
        followerCount: Int? = nil,
        stripeAccountId: String? = nil,
        following: [String]? = nil,
        favoriteGenres: [MusicGenre]? = nil
    ) {
        self.id = id
        self.email = email
        self.displayName = displayName
        self.role = role
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.profileImageBase64 = profileImageBase64
        self.stageName = stageName
        self.bio = bio
        self.genre = genre
        self.socialLinks = socialLinks
        self.totalEarnings = totalEarnings
        self.followerCount = followerCount
        self.stripeAccountId = stripeAccountId
        self.following = following
        self.favoriteGenres = favoriteGenres
    }
    
    // MARK: - Profile Image Helpers
    
    /// Convert Base64 string to UIImage
    public var profileImage: UIImage? {
        guard let base64String = profileImageBase64,
              let imageData = Data(base64Encoded: base64String) else {
            return nil
        }
        return UIImage(data: imageData)
    }
    
    /// Get initials for default avatar
    public var initials: String {
        let name = stageName ?? displayName
        let components = name.split(separator: " ")
        if components.count >= 2 {
            return "\(components[0].prefix(1))\(components[1].prefix(1))".uppercased()
        } else if let first = components.first {
            return String(first.prefix(2)).uppercased()
        }
        return "?"
    }
}

// MARK: - User Role
public enum UserRole: String, Codable, CaseIterable {
    case musician = "musician"
    case listener = "listener"
    
    public var displayName: String {
        switch self {
        case .musician:
            return "Performer"
        case .listener:
            return "Music Lover"
        }
    }
    
    public var description: String {
        switch self {
        case .musician:
            return "Share your music and connect with fans"
        case .listener:
            return "Discover street performers and support local artists"
        }
    }
}

// MARK: - Music Genre
public enum MusicGenre: String, Codable, CaseIterable {
    case rock = "Rock"
    case jazz = "Jazz"
    case classical = "Classical"
    case electronic = "Electronic"
    case folk = "Folk"
    case hiphop = "Hip-Hop"
    case country = "Country"
    case pop = "Pop"
    case blues = "Blues"
    case other = "Other"
}

// MARK: - Social Links
public struct SocialLinks: Codable, Equatable {
    public var instagram: String?
    public var youtube: String?
    public var spotify: String?
    public var soundcloud: String?
    public var website: String?
    
    public init(
        instagram: String? = nil,
        youtube: String? = nil,
        spotify: String? = nil,
        soundcloud: String? = nil,
        website: String? = nil
    ) {
        self.instagram = instagram
        self.youtube = youtube
        self.spotify = spotify
        self.soundcloud = soundcloud
        self.website = website
    }
}

// MARK: - Image Helpers
public extension User {
    /// Create a new user with a profile image
    /// Compresses and converts image to Base64
    static func createWithImage(
        id: String,
        email: String,
        displayName: String,
        role: UserRole,
        image: UIImage?,
        maxSizeKB: Int = 500
    ) -> User {
        var base64String: String? = nil
        
        if let image = image {
            base64String = ImageHelper.compressAndEncode(image: image, maxSizeKB: maxSizeKB)
        }
        
        return User(
            id: id,
            email: email,
            displayName: displayName,
            role: role,
            profileImageBase64: base64String
        )
    }
}
