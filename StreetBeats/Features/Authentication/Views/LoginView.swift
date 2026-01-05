//
//  LoginView.swift
//  StreetBeats
//
//  Login screen with email and password authentication
//

import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel = AuthViewModel()
    @State private var showSignUp = false
    @State private var showForgotPassword = false
    @FocusState private var focusedField: Field?
    
    enum Field: Hashable {
        case email, password
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Content
                ScrollView {
                    VStack(spacing: Spacing.xl) {
                        // Welcome Header
                        VStack(spacing: Spacing.sm) {
                            Image(systemName: "music.note")
                                .font(.system(size: 40))
                                .foregroundColor(AppColors.primary)
                                .padding(Spacing.md)
                                .background(
                                    Circle()
                                        .fill(AppColors.primary.opacity(0.1))
                                )
                            
                            Text("Welcome")
                                .font(Typography.Heading.h2)
                                .foregroundColor(AppColors.textPrimary)
                            
                            Text("Sign in to continue")
                                .font(Typography.Body.medium)
                                .foregroundColor(AppColors.textSecondary)
                        }
                        .padding(.top, Spacing.xxl)
                        
                        // Form Fields
                        VStack(spacing: Spacing.md) {
                            // Email Field
                            CustomTextField(
                                text: $viewModel.loginEmail,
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
                            
                            // Password Field
                            CustomTextField(
                                text: $viewModel.loginPassword,
                                placeholder: "Password",
                                icon: "lock",
                                isSecure: true,
                                textContentType: .password
                            )
                            .focused($focusedField, equals: .password)
                            .submitLabel(.go)
                            .onSubmit {
                                Task {
                                    await viewModel.login()
                                }
                            }
                            
                            // Forgot Password
                            Button("Forgot Password?") {
                                showForgotPassword = true
                            }
                            .font(Typography.Body.small)
                            .foregroundColor(AppColors.primary)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        
                        // Sign In Button
                        PrimaryButton(
                            title: "Sign In",
                            size: .large,
                            isLoading: viewModel.isLoading,
                            isDisabled: viewModel.loginEmail.isEmpty || viewModel.loginPassword.isEmpty,
                            action: {
                                Task {
                                    await viewModel.login()
                                }
                            }
                        )
                        
                        // Divider
                        HStack(spacing: Spacing.sm) {
                            Rectangle()
                                .fill(AppColors.border)
                                .frame(height: 1)
                            
                            Text("OR")
                                .font(Typography.Caption.large)
                                .foregroundColor(AppColors.textTertiary)
                            
                            Rectangle()
                                .fill(AppColors.border)
                                .frame(height: 1)
                        }
                        .padding(.vertical, Spacing.md)
                        
                        // Sign Up Link
                        HStack {
                            Text("Don't have an account?")
                                .font(Typography.Body.medium)
                                .foregroundColor(AppColors.textSecondary)
                            
                            Button("Sign Up") {
                                showSignUp = true
                            }
                            .font(Typography.Body.medium)
                            .fontWeight(.semibold)
                            .foregroundColor(AppColors.primary)
                        }
                    }
                    .padding(.horizontal, Spacing.lg)
                    .padding(.bottom, Spacing.xl)
                }
                
                // Demo Credentials Helper (DEBUG only)
                #if DEBUG
                VStack(spacing: Spacing.xs) {
                    Text("Test Accounts")
                        .font(Typography.Caption.small)
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.textTertiary)
                    Text("Musician: performer1@test.com | Test123!")
                        .font(Typography.Caption.small)
                        .foregroundColor(AppColors.textTertiary)
                    Text("Listener: listener1@test.com | Test123!")
                        .font(Typography.Caption.small)
                        .foregroundColor(AppColors.textTertiary)
                }
                .padding(Spacing.sm)
                .background(AppColors.warning.opacity(0.1))
                #endif
            }
            .background(Color.white)
            .ignoresSafeArea(.keyboard)
            .navigationBarHidden(true)
            .sheet(isPresented: $showSignUp) {
                SignUpView()
            }
            .sheet(isPresented: $showForgotPassword) {
                ForgotPasswordView()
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
}

#Preview {
    LoginView()
}
