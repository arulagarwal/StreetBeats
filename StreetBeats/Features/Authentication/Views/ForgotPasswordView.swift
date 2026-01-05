//
//  ForgotPasswordView.swift
//  StreetBeats
//
//  Authentication - Forgot Password Screen
//

import SwiftUI

struct ForgotPasswordView: View {
    @StateObject private var viewModel = AuthViewModel()
    @State private var email = ""
    @State private var showSuccessMessage = false
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background
                Color.white
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Navigation Bar
                    HStack {
                        Button(action: {
                            dismiss()
                        }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(AppColors.textPrimary)
                        }
                        
                        Spacer()
                    }
                    .padding(.horizontal, Spacing.lg)
                    .padding(.top, 20)
                    .padding(.bottom, 40)
                    
                    // Icon
                    Image(systemName: "lock.circle")
                        .font(.system(size: 80))
                        .foregroundColor(AppColors.primary)
                        .padding(.bottom, 30)
                    
                    // Header
                    VStack(spacing: Spacing.sm) {
                        Text("Reset Password")
                            .font(Typography.Heading.h2)
                            .foregroundColor(AppColors.textPrimary)
                        
                        Text("Enter your email address and we'll send you instructions to reset your password")
                            .font(Typography.Body.medium)
                            .foregroundColor(AppColors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, Spacing.xl)
                    }
                    .padding(.bottom, 40)
                    
                    // Email Field
                    CustomTextField(
                        text: $email,
                        placeholder: "Email",
                        icon: "envelope",
                        keyboardType: .emailAddress
                    )
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(.horizontal, Spacing.lg)
                    .padding(.bottom, 30)
                    
                    // Send Reset Link Button
                    PrimaryButton(
                        title: "Send Reset Link",
                        size: .large,
                        isLoading: viewModel.isLoading,
                        isDisabled: email.isEmpty,
                        action: {
                            Task {
                                await viewModel.resetPassword(email: email)
                                if !viewModel.showError {
                                    showSuccessMessage = true
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                        dismiss()
                                    }
                                }
                            }
                        }
                    )
                    .padding(.horizontal, Spacing.lg)
                    
                    Spacer()
                }
            }
            .navigationBarHidden(true)
            .alert("Success", isPresented: $showSuccessMessage) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Password reset instructions have been sent to your email")
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK") {
                    viewModel.clearError()
                }
            } message: {
                Text(viewModel.errorMessage)
            }
        }
    }
}

// MARK: - Preview
struct ForgotPasswordView_Previews: PreviewProvider {
    static var previews: some View {
        ForgotPasswordView()
    }
}
