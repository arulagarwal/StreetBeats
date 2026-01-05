//
//  Tip.swift
//  StreetBeats
//
//  Domain Model - Tip
//

import Foundation

public struct Tip: Codable, Identifiable, Equatable {
    public let id: String
    public let amount: Double
    public let senderId: String
    public let senderName: String
    public var senderProfileImageBase64: String?  // Listener's profile image
    public let performerId: String
    public let performerName: String
    public let performanceId: String?
    public let message: String?
    public let timestamp: Date
    public let status: TipStatus
    public let stripePaymentIntentId: String?  // Stripe payment reference
    
    public init(
        id: String,
        amount: Double,
        senderId: String,
        senderName: String,
        senderProfileImageBase64: String? = nil,
        performerId: String,
        performerName: String,
        performanceId: String? = nil,
        message: String? = nil,
        timestamp: Date = Date(),
        status: TipStatus = .pending,
        stripePaymentIntentId: String? = nil
    ) {
        self.id = id
        self.amount = amount
        self.senderId = senderId
        self.senderName = senderName
        self.senderProfileImageBase64 = senderProfileImageBase64
        self.performerId = performerId
        self.performerName = performerName
        self.performanceId = performanceId
        self.message = message
        self.timestamp = timestamp
        self.status = status
        self.stripePaymentIntentId = stripePaymentIntentId
    }
    
    public static func == (lhs: Tip, rhs: Tip) -> Bool {
        return lhs.id == rhs.id
    }
    
    public enum TipStatus: String, Codable {
        case pending = "pending"
        case completed = "completed"
        case failed = "failed"
    }
}
