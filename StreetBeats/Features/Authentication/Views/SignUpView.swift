//
//  SignUpView.swift
//  StreetBeats
//
//  Sign up screen for new user registration
//

import SwiftUI

struct SignUpView: View {
    @StateObject private var viewModel = AuthViewModel()
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?
    
    enum Field: Hashable {
        case fullName, email, password, confirmPassword
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Navigation Bar
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.title3)
                            .foregroundColor(AppColors.textPrimary)
                    }
                    
                    Spacer()
                }
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.md)
                
                // Content
                ScrollView {
                    VStack(spacing: Spacing.xl) {
                        // Header
                        VStack(spacing: Spacing.sm) {
                            Text("Create Account")
                                .font(Typography.Heading.h2)
                                .foregroundColor(AppColors.textPrimary)
                            
                            Text("Join the StreetBeat community")
                                .font(Typography.Body.medium)
                                .foregroundColor(AppColors.textSecondary)
                        }
                        .padding(.top, Spacing.lg)
                        
                        // Form Fields
                        VStack(spacing: Spacing.md) {
                            // Full Name Field
                            CustomTextField(
                                text: $viewModel.signUpFullName,
                                placeholder: "Full Name",
                                icon: "person",
                                textContentType: .name
                            )
                            .focused($focusedField, equals: .fullName)
                            .submitLabel(.next)
                            .onSubmit {
                                focusedField = .email
                            }
                            
                            // Email Field
                            CustomTextField(
                                text: $viewModel.signUpEmail,
                                placeholder: "Email",
                                icon: "envelope",
                                keyboardType: .emailAddress,
                                textContentType: .emailAddress
                            )
                            .focused($focusedField, equals: .email)
                            .submitLabel(.next)
                            .onSubmit {
                                focusedField = .password
                            }
                            
                            // Email validation indicator
                            if !viewModel.signUpEmail.isEmpty {
                                HStack {
                                    Image(systemName: isValidEmail(viewModel.signUpEmail) ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .font(.caption)
                                        .foregroundColor(isValidEmail(viewModel.signUpEmail) ? AppColors.success : AppColors.error)
                                    
                                    Text(isValidEmail(viewModel.signUpEmail) ? "Valid email" : "Please enter a valid email")
                                        .font(Typography.Caption.large)
                                        .foregroundColor(AppColors.textSecondary)
                                    
                                    Spacer()
                                }
                                .padding(.horizontal, Spacing.xs)
                            }
                            
                            // Password Field
                            CustomTextField(
                                text: $viewModel.signUpPassword,
                                placeholder: "Password",
                                icon: "lock",
                                isSecure: true,
                                textContentType: .newPassword
                            )
                            .focused($focusedField, equals: .password)
                            .submitLabel(.next)
                            .onSubmit {
                                focusedField = .confirmPassword
                            }
                            
                            // Password requirements
                            HStack {
                                Image(systemName: viewModel.signUpPassword.count >= 6 ? "checkmark.circle.fill" : "circle")
                                    .font(.caption)
                                    .foregroundColor(viewModel.signUpPassword.count >= 6 ? AppColors.success : AppColors.textTertiary)
                                
                                Text("At least 6 characters")
                                    .font(Typography.Caption.large)
                                    .foregroundColor(AppColors.textSecondary)
                                
                                Spacer()
                            }
                            .padding(.horizontal, Spacing.xs)
                            
                            // Confirm Password Field
                            CustomTextField(
                                text: $viewModel.signUpConfirmPassword,
                                placeholder: "Confirm Password",
                                icon: "lock",
                                isSecure: true,
                                textContentType: .newPassword
                            )
                            .focused($focusedField, equals: .confirmPassword)
                            .submitLabel(.done)
                            .onSubmit {
                                Task {
                                    await viewModel.signUp()
                                }
                            }
                            
                            // Password match indicator
                            if !viewModel.signUpPassword.isEmpty && !viewModel.signUpConfirmPassword.isEmpty {
                                HStack {
                                    Image(systemName: viewModel.signUpPassword == viewModel.signUpConfirmPassword ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .font(.caption)
                                        .foregroundColor(viewModel.signUpPassword == viewModel.signUpConfirmPassword ? AppColors.success : AppColors.error)
                                    
                                    Text(viewModel.signUpPassword == viewModel.signUpConfirmPassword ? "Passwords match" : "Passwords don't match")
                                        .font(Typography.Caption.large)
                                        .foregroundColor(AppColors.textSecondary)
                                    
                                    Spacer()
                                }
                                .padding(.horizontal, Spacing.xs)
                            }
                            
                            // Role Selection
                            VStack(alignment: .leading, spacing: Spacing.sm) {
                                Text("I am a")
                                    .font(Typography.Body.medium)
                                    .foregroundColor(AppColors.textSecondary)
                                
                                HStack(spacing: Spacing.md) {
                                    RoleSelectionButton(
                                        title: "Music Lover",
                                        icon: "heart.fill",
                                        isSelected: viewModel.signUpRole == .listener,
                                        action: { viewModel.signUpRole = .listener }
                                    )
                                    
                                    RoleSelectionButton(
                                        title: "Performer",
                                        icon: "music.mic",
                                        isSelected: viewModel.signUpRole == .musician,
                                        action: { viewModel.signUpRole = .musician }
                                    )
                                }
                            }
                            .padding(.top, Spacing.sm)
                        }
                        
                        // Terms and Conditions
                        Text("By signing up, you agree to our Terms of Service and Privacy Policy")
                            .font(Typography.Caption.large)
                            .foregroundColor(AppColors.textTertiary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, Spacing.md)
                        
                        // Continue Button
                        PrimaryButton(
                            title: "Continue",
                            size: .large,
                            isLoading: viewModel.isLoading,
                            isDisabled: !isFormValid,
                            action: {
                                Task {
                                    await viewModel.signUp()
                                }
                            }
                        )
                        
                        // Sign In Link
                        HStack {
                            Text("Already have an account?")
                                .font(Typography.Body.medium)
                                .foregroundColor(AppColors.textSecondary)
                            
                            Button("Sign In") {
                                dismiss()
                            }
                            .font(Typography.Body.medium)
                            .fontWeight(.semibold)
                            .foregroundColor(AppColors.primary)
                        }
                        .padding(.bottom, Spacing.xl)
                    }
                    .padding(.horizontal, Spacing.lg)
                }
            }
            .background(Color.white)
            .navigationBarHidden(true)
            .ignoresSafeArea(.keyboard)
            .onChange(of: viewModel.isAuthenticated) { isAuthenticated in
                if isAuthenticated {
                    dismiss()
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK") {
                    viewModel.showError = false
                }
            } message: {
                Text(viewModel.errorMessage)
            }
        }
        .onTapGesture {
            focusedField = nil
        }
    }
    
    private var isFormValid: Bool {
        !viewModel.signUpFullName.isEmpty &&
        !viewModel.signUpEmail.isEmpty &&
        isValidEmail(viewModel.signUpEmail) &&
        viewModel.signUpPassword.count >= 6 &&
        viewModel.signUpPassword == viewModel.signUpConfirmPassword
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format: "SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }
}

// MARK: - Role Selection Button
struct RoleSelectionButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.sm) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(isSelected ? AppColors.primary : AppColors.textSecondary)
                
                Text(title)
                    .font(Typography.Body.small)
                    .foregroundColor(isSelected ? AppColors.primary : AppColors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.md)
            .background(isSelected ? AppColors.primary.opacity(0.1) : AppColors.neutral50)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? AppColors.primary : AppColors.border, lineWidth: isSelected ? 2 : 1)
            )
        }
    }
}

#Preview {
    SignUpView()
}
