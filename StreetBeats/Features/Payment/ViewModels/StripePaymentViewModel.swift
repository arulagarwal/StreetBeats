//
//  StripePaymentViewModel.swift
//  StreetBeats
//
//  ViewModel for handling Stripe PaymentSheet payments
//

import SwiftUI
import StripePaymentSheet
import Combine

@MainActor
class StripePaymentViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published var isLoading = false
    @Published var isPreparing = false
    @Published var paymentSheetReady = false
    @Published var errorMessage: String?
    @Published var showError = false
    @Published var paymentCompleted = false
    @Published var selectedAmount: Double?
    
    // MARK: - Payment Sheet
    private(set) var paymentSheet: PaymentSheet?
    
    // MARK: - Dependencies
    private let stripeService = StripePaymentService.shared
    private let firestoreService = FirestoreService.shared
    
    // MARK: - Payment Context
    private var currentPerformer: User?
    private var currentSender: User?
    private var currentPaymentIntentId: String?
    private var currentPerformanceId: String?

    // MARK: - Public Methods
    
    /// Prepare the payment sheet for a tip
    /// - Parameters:
    ///   - amount: Amount in dollars
    ///   - performer: The performer receiving the tip
    ///   - sender: The user sending the tip
    ///   - performanceId: Optional performance ID to link the tip to a specific performance
    func preparePayment(amount: Double, performer: User, sender: User, performanceId: String? = nil) async {
        guard amount > 0 else {
            showError(message: "Please select a valid amount")
            return
        }
        
        isPreparing = true
        errorMessage = nil
        paymentSheetReady = false
        
        currentPerformer = performer
        currentSender = sender
        selectedAmount = amount
        currentPerformanceId = performanceId
        
        do {
            let params = try await stripeService.preparePaymentSheet(
                amount: amount,
                performer: performer,
                sender: sender
            )
            
            currentPaymentIntentId = params.paymentIntentId
            paymentSheet = stripeService.getPaymentSheet()
            paymentSheetReady = true
            
            print("PaymentSheet ready for $\(amount)")
            
        } catch let error as StripePaymentError {
            showError(message: error.localizedDescription)
        } catch {
            showError(message: "Failed to prepare payment: \(error.localizedDescription)")
        }
        
        isPreparing = false
    }

    /// Handle the result of a PaymentSheet presentation
    func handlePaymentResult(_ result: PaymentSheetResult) async {
        isLoading = true
        
        switch result {
        case .completed:
            print("Payment completed successfully")
            await saveCompletedTip()
            paymentCompleted = true
            
        case .canceled:
            print("Payment canceled by user")
            
        case .failed(let error):
            print("Payment failed: \(error.localizedDescription)")
            showError(message: "Payment failed: \(error.localizedDescription)")
        }
        
        // Clear payment state
        resetPaymentState()
        isLoading = false
    }
    
    /// Reset the payment state
    func resetPaymentState() {
        paymentSheet = nil
        paymentSheetReady = false
        currentPaymentIntentId = nil
        currentPerformanceId = nil
        stripeService.clearPaymentState()
    }
    
    /// Reset all state including selection
    func resetAll() {
        resetPaymentState()
        selectedAmount = nil
        paymentCompleted = false
        errorMessage = nil
        showError = false
    }

    // MARK: - Private Methods
    
    /// Save the completed tip to Firestore
    private func saveCompletedTip() async {
        guard let performer = currentPerformer,
              let sender = currentSender,
              let amount = selectedAmount else {
            print("Missing data to save tip")
            return
        }
        
        let tip = Tip(
            id: UUID().uuidString,
            amount: amount,
            senderId: sender.id,
            senderName: sender.displayName,
            performerId: performer.id,
            performerName: performer.displayName,
            performanceId: currentPerformanceId,
            message: nil,
            timestamp: Date(),
            status: .completed,
            stripePaymentIntentId: currentPaymentIntentId
        )
        
        do {
            try await firestoreService.createTip(tip)
            print("Tip saved to Firestore: \(tip.id) for performance: \(currentPerformanceId ?? "none")")
        } catch {
            print("Failed to save tip to Firestore: \(error)")
        }
    }
    
    /// Show an error message
    private func showError(message: String) {
        errorMessage = message
        showError = true
    }
}
