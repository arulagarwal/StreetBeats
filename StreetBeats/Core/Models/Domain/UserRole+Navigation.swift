//
//  UserRole+Navigation.swift
//  StreetBeats
//
//  Extension for UserRole navigation helpers
//

import Foundation

extension UserRole {
    var icon: String {
        switch self {
        case .musician: return "music.mic"
        case .listener: return "music.note"
        }
    }
    
    var navigationDescription: String {
        switch self {
        case .musician:
            return "Share your music with the world and earn tips from your audience"
        case .listener:
            return "Discover talented street performers and support them with tips"
        }
    }
}