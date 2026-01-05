//
//  Performer.swift
//  StreetBeats
//
//  Domain Model - Performer profile
//  Note: This model is used for display/UI purposes.
//  The main User model stores the actual data in Firestore.
//

import Foundation
import UIKit

public struct Performer: Identifiable, Codable, Equatable {
    public let id: String
    public let userId: String
    public var stageName: String
    public var displayName: String
    public var profileImageBase64: String?
    public var bio: String?
    public var genre: MusicGenre
    public var socialLinks: SocialLinks?
    public var rating: Double
    public var totalPerformances: Int
    public var totalEarnings: Double
    public var followerCount: Int
    public var isLive: Bool
    public var currentPerformanceId: String?
    public var joinDate: Date
    public var isVerified: Bool
    
    public init(
        id: String,
        userId: String,
        stageName: String,
        displayName: String,
        profileImageBase64: String? = nil,
        bio: String? = nil,
        genre: MusicGenre = .other,
        socialLinks: SocialLinks? = nil,
        rating: Double = 0.0,
        totalPerformances: Int = 0,
        totalEarnings: Double = 0.0,
        followerCount: Int = 0,
        isLive: Bool = false,
        currentPerformanceId: String? = nil,
        joinDate: Date = Date(),
        isVerified: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.stageName = stageName
        self.displayName = displayName
        self.profileImageBase64 = profileImageBase64
        self.bio = bio
        self.genre = genre
        self.socialLinks = socialLinks
        self.rating = rating
        self.totalPerformances = totalPerformances
        self.totalEarnings = totalEarnings
        self.followerCount = followerCount
        self.isLive = isLive
        self.currentPerformanceId = currentPerformanceId
        self.joinDate = joinDate
        self.isVerified = isVerified
    }
    
    // MARK: - Image Helper
    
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
        let name = stageName.isEmpty ? displayName : stageName
        let components = name.split(separator: " ")
        if components.count >= 2 {
            return "\(components[0].prefix(1))\(components[1].prefix(1))".uppercased()
        } else if let first = components.first {
            return String(first.prefix(2)).uppercased()
        }
        return "?"
    }
}
