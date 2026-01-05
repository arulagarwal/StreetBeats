//
//  StripeModels.swift
//  StreetBeats
//
//  Models for Stripe payment integration
//

import Foundation

// MARK: - API Request/Response Models

/// Request body for creating a PaymentIntent
struct CreatePaymentIntentRequest: Codable {
    let amount: Int           // Amount in cents
    let performerId: String
    let performerName: String
    let senderId: String
    let senderEmail: String
    let senderName: String
}

/// Response from the local server's /create-payment-intent endpoint
struct PaymentSheetParams: Codable {
    let clientSecret: String
    let ephemeralKey: String
    let customerId: String
    let publishableKey: String
    let paymentIntentId: String
}
//
//  StripeModels.swift (continued)
//  StreetBeats
//

// MARK: - Payment Result

/// Result of a payment attempt
enum StripePaymentResult {
    case completed(paymentIntentId: String)
    case canceled
    case failed(error: Error)
}

// MARK: - Payment Error

/// Errors that can occur during payment processing
enum StripePaymentError: LocalizedError {
    case serverError(String)
    case networkError
    case invalidAmount
    case invalidResponse
    case notAuthenticated
    case paymentSheetNotReady
    case unknown(Error)
    
    var errorDescription: String? {
        switch self {
        case .serverError(let message):
            return message
        case .networkError:
            return "Network error. Please check your connection and try again."
        case .invalidAmount:
            return "Invalid payment amount."
        case .invalidResponse:
            return "Received invalid response from server."
        case .notAuthenticated:
            return "You must be logged in to send a tip."
        case .paymentSheetNotReady:
            return "Payment is not ready. Please try again."
        case .unknown(let error):
            return error.localizedDescription
        }
    }
}
