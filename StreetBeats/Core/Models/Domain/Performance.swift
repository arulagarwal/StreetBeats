//
//  Performance.swift
//  StreetBeats
//
//  Domain Model - Performance
//

import Foundation
import CoreLocation

public struct Performance: Identifiable, Equatable {
    public let id: String
    public let performerId: String
    public let performerName: String
    public var performerProfileImageBase64: String?
    public var title: String
    public var description: String?
    public var genre: MusicGenre?
    public var location: CLLocation
    public var address: String?
    public var startTime: Date
    public var endTime: Date?
    public var isLive: Bool
    public var viewerCount: Int
    public var totalTips: Double
    public var distance: Double?
    public var createdAt: Date
    public var updatedAt: Date
    
    public init(
        id: String,
        performerId: String,
        performerName: String,
        performerProfileImageBase64: String? = nil,
        title: String,
        description: String? = nil,
        genre: MusicGenre? = nil,
        location: CLLocation,
        address: String? = nil,
        startTime: Date = Date(),
        endTime: Date? = nil,
        isLive: Bool = false,
        viewerCount: Int = 0,
        totalTips: Double = 0,
        distance: Double? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.performerId = performerId
        self.performerName = performerName
        self.performerProfileImageBase64 = performerProfileImageBase64
        self.title = title
        self.description = description
        self.genre = genre
        self.location = location
        self.address = address
        self.startTime = startTime
        self.endTime = endTime
        self.isLive = isLive
        self.viewerCount = viewerCount
        self.totalTips = totalTips
        self.distance = distance
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    public static func == (lhs: Performance, rhs: Performance) -> Bool {
        return lhs.id == rhs.id
    }
}
