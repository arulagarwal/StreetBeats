//
//  Transaction.swift
//  StreetBeats
//
//  Domain Model - Transaction for tips and payments
//

import Foundation

public struct Transaction: Identifiable, Codable, Equatable {
    public let id: String
    public let senderId: String
    public let senderName: String
    public let receiverId: String
    public let receiverName: String
    public let performanceId: String?
    public let amount: Double
    public let currency: String
    public let message: String?
    public let status: TransactionStatus
    public let paymentMethod: PaymentMethod
    public let createdAt: Date
    
    public init(
        id: String,
        senderId: String,
        senderName: String,
        receiverId: String,
        receiverName: String,
        performanceId: String? = nil,
        amount: Double,
        currency: String = "USD",
        message: String? = nil,
        status: TransactionStatus = .completed,
        paymentMethod: PaymentMethod = .card,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.senderId = senderId
        self.senderName = senderName
        self.receiverId = receiverId
        self.receiverName = receiverName
        self.performanceId = performanceId
        self.amount = amount
        self.currency = currency
        self.message = message
        self.status = status
        self.paymentMethod = paymentMethod
        self.createdAt = createdAt
    }
}

public enum TransactionStatus: String, Codable {
    case pending = "pending"
    case completed = "completed"
    case failed = "failed"
    case refunded = "refunded"
}

public enum PaymentMethod: String, Codable {
    case card = "card"
    case applePay = "apple_pay"
    case googlePay = "google_pay"
    case paypal = "paypal"
}