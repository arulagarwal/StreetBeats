//
//  RoleSelectionView.swift
//  StreetBeats
//
//  Role selection screen for choosing between Musician or Music Lover
//

import SwiftUI

struct RoleSelectionView: View {
    @ObservedObject var viewModel: AuthViewModel
    @State private var selectedRole: UserRole?
    @State private var isAnimating = false
    @Environment(\.dismiss) private var dismiss
    
    // Initializer for sheet-based usage (with external viewModel)
    init(viewModel: AuthViewModel) {
        self._viewModel = ObservedObject(wrappedValue: viewModel)
    }
    
    // Initializer for navigation-based usage (creates internal viewModel)
    init() {
        self._viewModel = ObservedObject(wrappedValue: AuthViewModel())
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: Spacing.md) {
                Text("I am a...")
                    .font(Typography.Heading.h1)
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Choose your role")
                    .font(Typography.Body.large)
                    .foregroundColor(AppColors.textSecondary)
            }
            .padding(.top, Spacing.xxxl)
            .padding(.bottom, Spacing.xl)
            
            // Role Cards
            VStack(spacing: Spacing.lg) {
                // Musician Card
                RoleCard(
                    role: .musician,
                    isSelected: selectedRole == .musician,
                    onTap: {
                        withAnimation(.spring()) {
                            selectedRole = .musician
                        }
                    }
                )
                
                // Music Lover Card
                RoleCard(
                    role: .listener,
                    isSelected: selectedRole == .listener,
                    onTap: {
                        withAnimation(.spring()) {
                            selectedRole = .listener
                        }
                    }
                )
            }
            .padding(.horizontal, Spacing.lg)
            
            Spacer()
            
            // Continue Button
            PrimaryButton(
                title: "Continue",
                size: .large,
                isLoading: viewModel.isLoading,
                isDisabled: selectedRole == nil,
                action: {
                    if let role = selectedRole {
                        Task {
                            await viewModel.selectRole(role)
                            if viewModel.isAuthenticated {
                                dismiss()
                            }
                        }
                    }
                }
            )
            .padding(.horizontal, Spacing.lg)
            .padding(.bottom, Spacing.xl)
        }
        .background(Color.white)
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                isAnimating = true
            }
        }
    }
}

// MARK: - Role Card Component
struct RoleCard: View {
    let role: UserRole
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: Spacing.md) {
                // Icon
                ZStack {
                    Circle()
                        .fill(isSelected ? AppColors.primary : AppColors.primary.opacity(0.1))
                        .frame(width: 80, height: 80)
                    
                    Image(systemName: role.icon)
                        .font(.system(size: 35))
                        .foregroundColor(isSelected ? .white : AppColors.primary)
                }
                
                // Title
                Text(role.displayName)
                    .font(Typography.Heading.h4)
                    .foregroundColor(isSelected ? AppColors.primary : AppColors.textPrimary)
                
                // Description
                Text(role.description)
                    .font(Typography.Body.small)
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Spacing.md)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.xl)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? AppColors.primary.opacity(0.05) : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? AppColors.primary : AppColors.border, lineWidth: isSelected ? 2 : 1)
            )
            .scaleEffect(isSelected ? 1.02 : 1.0)
            .shadow(color: isSelected ? AppColors.primary.opacity(0.2) : Color.clear, radius: 10)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    RoleSelectionView(viewModel: AuthViewModel())
}
