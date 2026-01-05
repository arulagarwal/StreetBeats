//
//  AuthenticationFlow.swift
//  StreetBeats
//
//  Authentication flow coordinator managing login, signup, and role selection
//

import SwiftUI

struct AuthenticationFlow: View {
    @StateObject private var authViewModel = AuthViewModel()
    @State private var showSplash = true
    
    var body: some View {
        ZStack {
            if showSplash {
                SplashView {
                    withAnimation {
                        showSplash = false
                    }
                }
                .transition(.opacity)
            } else if authViewModel.isAuthenticated {
                // Main app view will go here
                AuthFlowMainAppPlaceholder(authViewModel: authViewModel)
                    .transition(.opacity)
            } else {
                LoginView()
                    .environmentObject(authViewModel)
                    .transition(.opacity)
            }
        }
    }
}

// MARK: - Temporary Main App View (Placeholder for AuthenticationFlow)
struct AuthFlowMainAppPlaceholder: View {
    @ObservedObject var authViewModel: AuthViewModel
    
    var body: some View {
        NavigationView {
            VStack(spacing: Spacing.xl) {
                // User Info
                VStack(spacing: Spacing.sm) {
                    Image(systemName: authViewModel.selectedRole?.icon ?? "person.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(AppColors.primary)
                    
                    Text("Welcome!")
                        .font(Typography.Heading.h2)
                        .foregroundColor(AppColors.textPrimary)
                    
                    if let user = authViewModel.currentUser {
                        Text(user.displayName)
                            .font(Typography.Body.large)
                            .foregroundColor(AppColors.textSecondary)
                        
                        Text(user.email)
                            .font(Typography.Caption.large)
                            .foregroundColor(AppColors.textTertiary)
                        
                        if let role = authViewModel.selectedRole {
                            Text("Logged in as: \(role.displayName)")
                                .font(Typography.Body.medium)
                                .foregroundColor(AppColors.primary)
                                .padding(.top, Spacing.sm)
                        }
                    }
                }
                
                Spacer()
                
                // Sign Out Button
                SecondaryButton(
                    title: "Sign Out",
                    size: .large,
                    action: {
                        authViewModel.signOut()
                    }
                )
                .padding(.horizontal, Spacing.lg)
            }
            .padding(.vertical, Spacing.xl)
            .navigationTitle("Profile")
        }
    }
}

#Preview {
    AuthenticationFlow()
}
