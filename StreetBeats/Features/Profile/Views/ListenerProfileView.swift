//
//  ListenerProfileView.swift
//  StreetBeats
//
//  Profile view for listeners - Connected to Firebase
//

import SwiftUI

struct ListenerProfileView: View {
    @StateObject private var viewModel = ProfileViewModel()
    @EnvironmentObject var coordinator: NavigationCoordinator
    @State private var showEditProfile = false
    @State private var showFollowing = false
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
                                
                                // Stats Section
                                statsSection
                                
                                // Favorites Section
                                favoritesSection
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
            EditProfileView(isPerformer: false)
        }
        .onChange(of: showEditProfile) { isPresented in
            // Refresh profile when edit sheet is dismissed
            if !isPresented {
                viewModel.loadListenerProfile()
            }
        }
        .sheet(isPresented: $showFollowing) {
            FollowingView()
        }
        .onChange(of: showFollowing) { isShowing in
            // Refresh profile when Following sheet is dismissed
            if !isShowing {
                viewModel.loadListenerProfile()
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
        viewModel.loadListenerProfile()
        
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
extension ListenerProfileView {
    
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
                } else if let image = viewModel.listenerProfile?.profileImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 100, height: 100)
                        .clipShape(Circle())
                } else {
                    Text(String(viewModel.listenerProfile?.name.prefix(1) ?? "?"))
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
                    Text(viewModel.listenerProfile?.name ?? "Unknown")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(AppColors.textPrimary)
                }
                
                if let username = viewModel.listenerProfile?.username, !username.isEmpty {
                    Text("@\(username)")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            
            // Bio
            if let bio = viewModel.listenerProfile?.bio, !bio.isEmpty {
                Text(bio)
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 20)
            }
        }
    }
    
    private var statsSection: some View {
        HStack(spacing: 0) {
            // Following
            Button(action: {
                showFollowing = true
            }) {
                VStack(spacing: 4) {
                    Text("\(viewModel.listenerProfile?.followingCount ?? 0)")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(AppColors.textPrimary)
                    
                    Text("Following")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textSecondary)
                }
                .frame(maxWidth: .infinity)
            }
            
            Divider()
                .frame(height: 40)
                .background(AppColors.neutral200)
            
            // Attended
            VStack(spacing: 4) {
                Text("\(viewModel.listenerProfile?.showsAttended ?? 0)")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Attended")
                    .font(.system(size: 12))
                    .foregroundColor(AppColors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            
            Divider()
                .frame(height: 40)
                .background(AppColors.neutral200)
            
            // Tips Given
            VStack(spacing: 4) {
                Text("$\(viewModel.listenerProfile?.totalTipsGiven ?? 0)")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Tips Given")
                    .font(.system(size: 12))
                    .foregroundColor(AppColors.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 20)
        .background(AppColors.neutral50)
        .cornerRadius(16)
    }
    
    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Section Header
            HStack {
                Text("Favorites")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                if !viewModel.favoriteArtists.isEmpty {
                    Button(action: {
                        showFollowing = true
                    }) {
                        Text("See All")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.primary)
                    }
                }
            }
            
            // Favorites List
            if viewModel.favoriteArtists.isEmpty {
                emptyFavoritesView
            } else {
                VStack(spacing: 12) {
                    ForEach(viewModel.favoriteArtists.prefix(3)) { artist in
                        FavoriteArtistRow(artist: artist)
                    }
                }
            }
        }
    }
    
    private var emptyFavoritesView: some View {
        VStack(spacing: 12) {
            Image(systemName: "heart.slash")
                .font(.system(size: 32))
                .foregroundColor(AppColors.neutral300)
            
            Text("No favorites yet")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
            
            Button(action: {
                // Navigate to Discovery tab
                coordinator.switchTab(to: 2)
            }) {
                Text("Discover Artists")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(AppColors.primary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(AppColors.neutral50)
        .cornerRadius(12)
    }
}

// MARK: - Favorite Artist Row
struct FavoriteArtistRow: View {
    let artist: Artist
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar
            Circle()
                .fill(AppColors.neutral100)
                .frame(width: 48, height: 48)
                .overlay(
                    Text(String(artist.name.prefix(1)))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(AppColors.primary)
                )
            
            // Artist Info
            VStack(alignment: .leading, spacing: 4) {
                Text(artist.name)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(AppColors.textPrimary)
                
                Text(artist.genre)
                    .font(.system(size: 13))
                    .foregroundColor(AppColors.textSecondary)
            }
            
            Spacer()
            
            // Favorite Icon
            Image(systemName: "heart.fill")
                .font(.system(size: 18))
                .foregroundColor(AppColors.primary)
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppColors.neutral200, lineWidth: 1)
        )
    }
}

// MARK: - Preview
struct ListenerProfileView_Previews: PreviewProvider {
    static var previews: some View {
        ListenerProfileView()
    }
}
