//
//  StripePaymentService.swift
//  StreetBeats
//
//  Service for handling Stripe payments using PaymentSheet
//

import Foundation
import UIKit
import StripePaymentSheet

/// Service responsible for Stripe payment operations
@MainActor
class StripePaymentService {
    
    // MARK: - Singleton
    static let shared = StripePaymentService()
    
    // MARK: - Properties
    private var paymentSheet: PaymentSheet?
    private var currentPaymentIntentId: String?
    
    /// Base URL for the local payment server
    private var serverBaseURL: String {
        // In development, hit localhost
        // For physical device testing, use your computer's IP address
        #if targetEnvironment(simulator)
        return "http://localhost:3000"
        #else
        // For physical device, replace with your Mac's local IP
        // Find it via: System Preferences > Network
        // Example: "http://192.168.1.100:3000"
        return "http://localhost:3000"
        #endif
    }
    
    // MARK: - Initialization
    private init() {}

    // MARK: - Public Methods
    
    /// Prepare PaymentSheet for a tip
    /// - Parameters:
    ///   - amount: Amount in dollars (e.g., 10.0 for $10)
    ///   - performer: The performer receiving the tip
    ///   - sender: The user sending the tip
    /// - Returns: PaymentSheetParams if successful
    func preparePaymentSheet(
        amount: Double,
        performer: User,
        sender: User
    ) async throws -> PaymentSheetParams {
        // Convert to cents
        let amountInCents = Int(amount * 100)
        
        // Fetch payment parameters from local server
        let params = try await fetchPaymentSheetParams(
            amount: amountInCents,
            performerId: performer.id,
            performerName: performer.displayName,
            senderId: sender.id,
            senderEmail: sender.email,
            senderName: sender.displayName
        )
        
        // Store the payment intent ID for later reference
        currentPaymentIntentId = params.paymentIntentId
        
        // Configure PaymentSheet
        var configuration = PaymentSheet.Configuration()
        configuration.merchantDisplayName = "StreetBeats"
        configuration.customer = .init(
            id: params.customerId,
            ephemeralKeySecret: params.ephemeralKey
        )
        configuration.allowsDelayedPaymentMethods = false
        
        // Create PaymentSheet instance
        paymentSheet = PaymentSheet(
            paymentIntentClientSecret: params.clientSecret,
            configuration: configuration
        )
        
        return params
    }

    /// Present the PaymentSheet
    /// - Parameter viewController: The view controller to present from
    /// - Returns: The result of the payment
    func presentPaymentSheet(from viewController: UIViewController) async -> StripePaymentResult {
        guard let paymentSheet = paymentSheet else {
            return .failed(error: StripePaymentError.paymentSheetNotReady)
        }
        
        return await withCheckedContinuation { continuation in
            paymentSheet.present(from: viewController) { [weak self] result in
                switch result {
                case .completed:
                    let intentId = self?.currentPaymentIntentId ?? "unknown"
                    continuation.resume(returning: .completed(paymentIntentId: intentId))
                    
                case .canceled:
                    continuation.resume(returning: .canceled)
                    
                case .failed(let error):
                    continuation.resume(returning: .failed(error: error))
                }
                
                // Clear the payment sheet after use
                self?.paymentSheet = nil
                self?.currentPaymentIntentId = nil
            }
        }
    }
    
    /// Get the current PaymentSheet (for SwiftUI integration)
    func getPaymentSheet() -> PaymentSheet? {
        return paymentSheet
    }
    
    /// Clear the current payment state
    func clearPaymentState() {
        paymentSheet = nil
        currentPaymentIntentId = nil
    }

    // MARK: - Private Methods
    
    /// Fetch PaymentSheet parameters from the local server
    private func fetchPaymentSheetParams(
        amount: Int,
        performerId: String,
        performerName: String,
        senderId: String,
        senderEmail: String,
        senderName: String
    ) async throws -> PaymentSheetParams {
        
        let url = URL(string: "\(serverBaseURL)/create-payment-intent")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody = CreatePaymentIntentRequest(
            amount: amount,
            performerId: performerId,
            performerName: performerName,
            senderId: senderId,
            senderEmail: senderEmail,
            senderName: senderName
        )
        
        request.httpBody = try JSONEncoder().encode(requestBody)
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw StripePaymentError.invalidResponse
            }
            
            if httpResponse.statusCode != 200 {
                // Try to decode error message
                if let errorResponse = try? JSONDecoder().decode(ServerErrorResponse.self, from: data) {
                    throw StripePaymentError.serverError(errorResponse.message ?? errorResponse.error)
                }
                throw StripePaymentError.serverError("Server returned status \(httpResponse.statusCode)")
            }
            
            let params = try JSONDecoder().decode(PaymentSheetParams.self, from: data)
            return params
            
        } catch let error as StripePaymentError {
            throw error
        } catch is URLError {
            throw StripePaymentError.networkError
        } catch {
            throw StripePaymentError.unknown(error)
        }
    }
}

// MARK: - Helper Types

private struct ServerErrorResponse: Codable {
    let error: String
    let message: String?
}
