//
//  PerformerProfileView.swift
//  StreetBeats
//
//  Profile screen for performers - Connected to Firebase
//

import SwiftUI

struct PerformerProfileView: View {
    @StateObject private var viewModel = ProfileViewModel()
    @EnvironmentObject var coordinator: NavigationCoordinator
    @State private var showEditProfile = false
    @State private var showLogoutAlert = false
    @State private var isInitialLoad = true
    
    var body: some View {
        ZStack {
            if isInitialLoad && viewModel.isLoading {
                // Full screen loader on initial load
                ProfileLoadingView()
            } else {
                // Main content
                VStack(spacing: 0) {
                    // Header
                    headerView
                    
                    if viewModel.isLoading {
                        Spacer()
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                        Spacer()
                    } else {
                        ScrollView {
                            VStack(spacing: 24) {
                                // Profile Info Section
                                profileInfoSection
                                
                                // Stats Row
                                statsRow
                                
                                // Start Performing Button
                                startPerformingButton
                                
                                // This Month Section
                                thisMonthSection
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 24)
                            .padding(.bottom, 24)
                        }
                    }
                }
                .background(Color.white)
            }
        }
        .safeAreaInset(edge: .top) {
            Color.clear.frame(height: 0)
        }
        .sheet(isPresented: $showEditProfile) {
            EditProfileView(isPerformer: true)
        }
        .onChange(of: showEditProfile) { isPresented in
            // Refresh profile when edit sheet is dismissed
            if !isPresented {
                viewModel.loadPerformerProfile()
            }
        }
        .alert("Logout", isPresented: $showLogoutAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Logout", role: .destructive) {
                viewModel.logout()
            }
        } message: {
            Text("Are you sure you want to logout?")
        }
        .onAppear {
            loadProfile()
        }
    }
    
    private func loadProfile() {
        viewModel.loadPerformerProfile()
        
        // After initial load completes, set isInitialLoad to false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            if !viewModel.isLoading {
                withAnimation {
                    isInitialLoad = false
                }
            } else {
                // Check again after a delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    withAnimation {
                        isInitialLoad = false
                    }
                }
            }
        }
    }
}

// MARK: - View Components
extension PerformerProfileView {
    
    private var headerView: some View {
        HStack {
            Text("Profile")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Spacer()
            
            // Logout Button
            Button(action: {
                showLogoutAlert = true
            }) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 18))
                    .foregroundColor(AppColors.error)
                    .frame(width: 32, height: 32)
                    .background(AppColors.error.opacity(0.1))
                    .clipShape(Circle())
            }
            
            Button(action: {
                showEditProfile = true
            }) {
                Image(systemName: "pencil")
                    .font(.system(size: 18))
                    .foregroundColor(AppColors.textPrimary)
                    .frame(width: 32, height: 32)
                    .background(AppColors.neutral100)
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }
    
    private var profileInfoSection: some View {
        VStack(spacing: 16) {
            // Avatar with loading state
            ZStack {
                Circle()
                    .fill(AppColors.neutral100)
                    .frame(width: 100, height: 100)
                
                if viewModel.isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                } else if let image = viewModel.performerProfile?.profileImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 100, height: 100)
                        .clipShape(Circle())
                } else {
                    Text(String(viewModel.performerProfile?.name.prefix(1) ?? "?"))
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundColor(AppColors.primary)
                }
            }
            .frame(width: 100, height: 100)
            .overlay(
                Circle()
                    .stroke(AppColors.neutral200, lineWidth: 1)
            )
            
            // Name and Username
            VStack(spacing: 4) {
                if viewModel.isLoading {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppColors.neutral200)
                        .frame(width: 120, height: 24)
                } else {
                    Text(viewModel.performerProfile?.name ?? "Unknown")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(AppColors.textPrimary)
                }
                
                if let username = viewModel.performerProfile?.username, !username.isEmpty {
                    Text("@\(username)")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            
            // Bio
            if let bio = viewModel.performerProfile?.bio, !bio.isEmpty {
                Text(bio)
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 20)
            }
        }
    }
    
    private var statsRow: some View {
        HStack(spacing: 0) {
            // Followers
            VStack(spacing: 4) {
                Text(viewModel.performerProfile?.formattedFollowers ?? "0")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Followers")
                    .font(.system(size: 12))
                    .foregroundColor(AppColors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            
            Divider()
                .frame(height: 40)
                .background(AppColors.neutral200)
            
            // Shows
            VStack(spacing: 4) {
                Text("\(viewModel.performerProfile?.shows ?? 0)")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Shows")
                    .font(.system(size: 12))
                    .foregroundColor(AppColors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            
            Divider()
                .frame(height: 40)
                .background(AppColors.neutral200)
            
            // Tips
            VStack(spacing: 4) {
                Text(viewModel.performerProfile?.tipsReceived ?? "$0")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Tips")
                    .font(.system(size: 12))
                    .foregroundColor(AppColors.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 20)
        .background(AppColors.neutral50)
        .cornerRadius(16)
    }
    
    private var startPerformingButton: some View {
        Button(action: {
            coordinator.switchTab(to: 1) // Go Live tab
        }) {
            HStack(spacing: 12) {
                if viewModel.activePerformance != nil {
                    // Currently Live - pulsing dot in fixed frame
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 10, height: 10)
                    }
                    .frame(width: 12, height: 12)
                    
                    Text("Currently Live")
                        .font(.system(size: 17, weight: .semibold))
                    
                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .semibold))
                } else {
                    Image(systemName: "location.fill")
                        .font(.system(size: 16))
                    
                    Text("Start Performing")
                        .font(.system(size: 17, weight: .semibold))
                }
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(viewModel.activePerformance != nil ? Color.red : AppColors.primary)
            .cornerRadius(16)
        }
    }
    
    private var thisMonthSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("This Month")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
            
            VStack(spacing: 12) {
                // Performances
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: "music.note")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.primary)
                        
                        Text("Performances")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    
                    Spacer()
                    
                    Text("\(viewModel.performerProfile?.monthlyShows ?? 0) shows")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.textPrimary)
                }
                
                Divider()
                
                // Tips Received
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: "dollarsign.circle")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.success)
                        
                        Text("Tips Received")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    
                    Spacer()
                    
                    Text(viewModel.performerProfile?.formattedEarnings ?? "$0")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.success)
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(AppColors.neutral200, lineWidth: 1)
            )
        }
    }
}

// MARK: - Profile Loading View
struct ProfileLoadingView: View {
    var body: some View {
        VStack(spacing: 0) {
            // Header placeholder
            HStack {
                Text("Profile")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 16)
            
            Spacer()
            
            // Loading content
            VStack(spacing: 24) {
                // Avatar skeleton
                Circle()
                    .fill(AppColors.neutral100)
                    .frame(width: 100, height: 100)
                    .overlay(
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                    )
                
                // Name skeleton
                RoundedRectangle(cornerRadius: 4)
                    .fill(AppColors.neutral200)
                    .frame(width: 150, height: 24)
                
                // Username skeleton
                RoundedRectangle(cornerRadius: 4)
                    .fill(AppColors.neutral100)
                    .frame(width: 100, height: 16)
                
                // Loading text
                Text("Loading profile...")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                    .padding(.top, 8)
            }
            
            Spacer()
        }
        .background(Color.white)
    }
}

// MARK: - Preview
struct PerformerProfileView_Previews: PreviewProvider {
    static var previews: some View {
        PerformerProfileView()
            .environmentObject(NavigationCoordinator.shared)
    }
}
