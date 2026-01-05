//
//  TipPaymentView.swift
//  StreetBeats
//
//  Tip payment view using Stripe PaymentSheet
//

import SwiftUI
import StripePaymentSheet

// MARK: - Tippable Protocol
/// Protocol for any entity that can receive tips
protocol Tippable {
    var id: String { get }
    var displayName: String { get }
    var email: String { get }
    var profileImageBase64: String? { get }
}

// Make User conform to Tippable
extension User: Tippable {}

// Make Artist conform to Tippable (with default email)
// Note: Artist already has profileImageBase64 property, so we only need displayName and email
extension Artist: Tippable {
    var displayName: String { name }
    var email: String { "\(id)@streetbeats.app" }  // Placeholder for Artist
}

struct TipPaymentView: View {
    @StateObject private var viewModel = StripePaymentViewModel()
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var appState = AppState.shared
    
    // Performer info - can be User or Artist
    let performerId: String
    let performerName: String
    let performerEmail: String
    let performerImageBase64: String?
    
    // Optional performance ID for linking tips to a specific performance
    let performanceId: String?
    
    // Predefined tip amounts
    private let predefinedAmounts: [Double] = [1, 5, 10, 20, 50]
    
    // Custom amount state
    @State private var customAmount: String = ""
    @State private var showingCustomInput = false
    @State private var selectedAmount: Double?
    
    // MARK: - Initializers
    
    /// Initialize with a User
    init(performer: User, performanceId: String? = nil) {
        self.performerId = performer.id
        self.performerName = performer.displayName
        self.performerEmail = performer.email
        self.performerImageBase64 = performer.profileImageBase64
        self.performanceId = performanceId
    }
    
    /// Initialize with an Artist
    init(artist: Artist, performanceId: String? = nil) {
        self.performerId = artist.id
        self.performerName = artist.name
        self.performerEmail = "\(artist.id)@streetbeats.app"  // Placeholder
        self.performerImageBase64 = nil
        self.performanceId = performanceId
    }
    
    /// Initialize with raw values (for backward compatibility)
    init(performerId: String, performerName: String, performerEmail: String = "", performerImageBase64: String? = nil, performanceId: String? = nil) {
        self.performerId = performerId
        self.performerName = performerName
        self.performerEmail = performerEmail.isEmpty ? "\(performerId)@streetbeats.app" : performerEmail
        self.performerImageBase64 = performerImageBase64
        self.performanceId = performanceId
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header with performer info
                performerHeader
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Amount selection
                        amountSelectionSection

                        // Info message
                        infoMessage
                        
                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                }
                
                // Bottom pay button
                bottomSection
            }
            .background(Color.white)
            .navigationBarHidden(true)
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "An error occurred")
            }
            .alert("Success!", isPresented: $viewModel.paymentCompleted) {
                Button("Done") {
                    dismiss()
                }
            } message: {
                Text("Your tip of $\(String(format: "%.2f", selectedAmount ?? 0)) was sent to \(performerName)!")
            }
        }
    }
}

// MARK: - View Components
extension TipPaymentView {
    
    private var performerHeader: some View {
        ZStack {
            // Back button
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(AppColors.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(Color.white)
                        .clipShape(Circle())
                        .shadow(color: AppColors.shadow, radius: 2, x: 0, y: 1)
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            
            // Centered performer info
            VStack(spacing: 8) {
                // Avatar
                if let base64 = performerImageBase64,
                   let imageData = Data(base64Encoded: base64),
                   let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 80, height: 80)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(AppColors.primary.opacity(0.1))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 32))
                                .foregroundColor(AppColors.primary)
                        )
                }
                
                Text(performerName)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Send a tip to support this artist")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
            }
        }
        .padding(.top, 60)
        .padding(.bottom, 32)
        .background(AppColors.primary.opacity(0.05))
    }
    
    private var amountSelectionSection: some View {
        VStack(spacing: 16) {
            Text("Choose Amount")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // First row: $1, $5, $10
            HStack(spacing: 12) {
                ForEach(predefinedAmounts.prefix(3), id: \.self) { amount in
                    TipSelectionButton(
                        amount: amount,
                        isSelected: selectedAmount == amount && !showingCustomInput
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedAmount = amount
                            showingCustomInput = false
                            customAmount = ""
                        }
                    }
                }
            }
            
            // Second row: $20, $50, Custom
            HStack(spacing: 12) {
                ForEach(predefinedAmounts.suffix(2), id: \.self) { amount in
                    TipSelectionButton(
                        amount: amount,
                        isSelected: selectedAmount == amount && !showingCustomInput
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedAmount = amount
                            showingCustomInput = false
                            customAmount = ""
                        }
                    }
                }
                
                TipSelectionButton(
                    title: "Custom",
                    isSelected: showingCustomInput
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showingCustomInput = true
                        selectedAmount = nil
                    }
                }
            }
            
            // Custom amount input
            if showingCustomInput {
                HStack {
                    Text("$")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(AppColors.textPrimary)
                    
                    TextField("Enter amount", text: $customAmount)
                        .font(.system(size: 20, weight: .medium))
                        .keyboardType(.decimalPad)
                        .onChange(of: customAmount) { _, newValue in
                            if let amount = Double(newValue), amount > 0 {
                                selectedAmount = amount
                            } else {
                                selectedAmount = nil
                            }
                        }
                }
                .padding()
                .background(AppColors.neutral100)
                .cornerRadius(12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
    
    private var infoMessage: some View {
        HStack(spacing: 12) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 16))
                .foregroundColor(AppColors.info.opacity(0.8))
            
            Text("100% of your tip goes directly to the artist")
                .font(.system(size: 13))
                .foregroundColor(AppColors.textSecondary)
            
            Spacer()
        }
        .padding(16)
        .background(AppColors.info.opacity(0.08))
        .cornerRadius(12)
    }
    
    private var bottomSection: some View {
        VStack(spacing: 0) {
            Divider()
            
            VStack(spacing: 16) {
                // Selected amount display
                if let amount = selectedAmount {
                    HStack {
                        Text("Tip Amount")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.textSecondary)
                        
                        Spacer()
                        
                        Text(String(format: "$%.2f", amount))
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(AppColors.textPrimary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }
                
                // Pay Button - Prepare payment when tapped
                Button(action: {
                    prepareAndPresentPayment()
                }) {
                    HStack {
                        if viewModel.isPreparing || viewModel.isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("Pay with Stripe")
                                .font(.system(size: 17, weight: .semibold))
                        }
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(payButtonBackground)
                    .cornerRadius(16)
                }
                .disabled(!canPay)
                .padding(.horizontal, 20)
                .padding(.bottom, 34)
            }
            .background(Color.white)
        }
    }
    
    private var payButtonBackground: Color {
        canPay ? AppColors.primary : AppColors.neutral300
    }
    
    private var canPay: Bool {
        guard let amount = selectedAmount else { return false }
        return amount > 0 && !viewModel.isPreparing && !viewModel.isLoading
    }
    
    // MARK: - Actions
    
    private func prepareAndPresentPayment() {
        guard let amount = selectedAmount, amount > 0 else { return }
        guard let sender = appState.currentUser else {
            viewModel.showError = true
            viewModel.errorMessage = "You must be logged in to send a tip"
            return
        }
        
        // Create a temporary User object for the performer
        let performer = User(
            id: performerId,
            email: performerEmail,
            displayName: performerName,
            role: .musician,
            createdAt: Date(),
            updatedAt: Date()
        )
        
        Task {
            // First prepare the payment sheet
            await viewModel.preparePayment(
                amount: amount,
                performer: performer,
                sender: sender,
                performanceId: performanceId
            )
            
            // If preparation succeeded, present the PaymentSheet
            if viewModel.paymentSheetReady, let paymentSheet = viewModel.paymentSheet {
                // Get the root view controller to present from
                guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                      let rootVC = windowScene.windows.first?.rootViewController else {
                    return
                }
                
                // Find the topmost presented controller
                var topVC = rootVC
                while let presented = topVC.presentedViewController {
                    topVC = presented
                }
                
                // Present the PaymentSheet
                paymentSheet.present(from: topVC) { result in
                    Task {
                        await viewModel.handlePaymentResult(result)
                    }
                }
            }
        }
    }
}

// MARK: - Tip Amount Selection Button (Local to this view)
private struct TipSelectionButton: View {
    var amount: Double? = nil
    var title: String? = nil
    let isSelected: Bool
    let action: () -> Void
    
    var displayText: String {
        if let title = title {
            return title
        } else if let amount = amount {
            return "$\(Int(amount))"
        }
        return ""
    }
    
    var body: some View {
        Button(action: action) {
            Text(displayText)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(isSelected ? .white : AppColors.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(isSelected ? AppColors.primary : AppColors.neutral100)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isSelected ? AppColors.primary : Color.clear, lineWidth: 2)
                )
        }
    }
}

// MARK: - Preview
struct TipPaymentView_Previews: PreviewProvider {
    static var previews: some View {
        TipPaymentView(
            performerId: "preview_performer",
            performerName: "Sarah Martinez"
        )
    }
}
