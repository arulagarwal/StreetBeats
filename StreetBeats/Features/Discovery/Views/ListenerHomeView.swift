//
//  ListenerHomeView.swift
//  StreetBeats
//
//  Listener Home Screen - Discovery Flow
//

import SwiftUI
import CoreLocation

struct ListenerHomeView: View {
    // ViewModel injected from parent (ListenerTabView) for shared state
    @ObservedObject var viewModel: DiscoveryViewModel
    @EnvironmentObject var coordinator: NavigationCoordinator
    @State private var selectedArtist: User?
    @State private var showArtistProfile = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    // Header Section
                    HeaderSection(
                        userName: viewModel.userName,
                        onProfileTap: {
                            coordinator.switchTab(to: 3) // Profile tab
                        }
                    )
                    
                    // Current Location Card
                    CurrentLocationSection(
                        location: viewModel.currentLocation,
                        onFindPerformers: {
                            coordinator.switchTab(to: 1) // Map tab
                        }
                    )
                    
                    // Live Now Section
                    if let featured = viewModel.featuredPerformance {
                        LiveNowSection(
                            performance: featured,
                            onViewMap: {
                                coordinator.switchTab(to: 1) // Map tab
                            }
                        )
                    }
                    
                    // Following Section
                    FollowingSection(
                        following: viewModel.followingArtists,
                        onViewAll: {
                            coordinator.switchTab(to: 2) // Following tab
                        },
                        onSelectArtist: { user in
                            selectedArtist = user
                            showArtistProfile = true
                        }
                    )
                    
                    // Bottom spacing for tab bar
                    Spacer()
                        .frame(height: Spacing.xxl)
                }
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.md)
            }
            .background(Color(.systemGroupedBackground))
            .ignoresSafeArea(edges: .bottom)
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showArtistProfile) {
                if let user = selectedArtist {
                    ArtistProfileView(artist: Artist(
                        id: user.id,
                        name: user.stageName ?? user.displayName,
                        genre: user.genre?.rawValue ?? "Music",
                        instrument: "",
                        bio: user.bio ?? "",
                        profileImageBase64: user.profileImageBase64,
                        followersCount: user.followerCount ?? 0,
                        showsCount: 0,
                        tipsReceived: formatCurrency(user.totalEarnings ?? 0),
                        isLive: false,
                        currentLocation: nil
                    ))
                }
            }
            .refreshable {
                await viewModel.refreshData()
            }
        }
    }
    
    private func formatCurrency(_ amount: Double) -> String {
        if amount >= 1000 {
            return String(format: "$%.1fK", amount / 1000.0)
        }
        return String(format: "$%.0f", amount)
    }
}

// MARK: - Header Section
private struct HeaderSection: View {
    let userName: String
    let onProfileTap: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Hey, \(userName)!")
                    .font(Typography.Heading.h2)
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Discover live music near you")
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textSecondary)
            }
            
            Spacer()
            
            // Profile avatar
            Button(action: onProfileTap) {
                Circle()
                    .fill(AppColors.neutral300)
                    .frame(width: 48, height: 48)
                    .overlay(
                        Image(systemName: "person.fill")
                            .foregroundColor(AppColors.neutral600)
                            .font(.system(size: 20))
                    )
            }
        }
        .padding(.vertical, Spacing.sm)
    }
}

// MARK: - Current Location Section
private struct CurrentLocationSection: View {
    let location: String
    let onFindPerformers: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // Custom Location Card
            VStack(alignment: .leading, spacing: Spacing.md) {
                HStack(spacing: Spacing.sm) {
                    // Location icon
                    Circle()
                        .fill(AppColors.primary.opacity(0.1))
                        .frame(width: 40, height: 40)
                        .overlay(
                            Image(systemName: "location.fill")
                                .foregroundColor(AppColors.primary)
                                .font(.system(size: 18))
                        )
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Current Location")
                            .font(Typography.Heading.h5)
                            .foregroundColor(AppColors.textPrimary)
                        
                        Text(location)
                            .font(Typography.Body.medium)
                            .foregroundColor(AppColors.textSecondary)
                    }
                    
                    Spacer()
                }
                
                // Find Performers Button
                PrimaryButton(
                    title: "Find Performers Near Me",
                    size: .medium,
                    action: onFindPerformers
                )
            }
            .padding(Spacing.md)
            .background(AppColors.surface)
            .cornerRadius(12)
            .shadow(color: Shadows.medium.color, radius: Shadows.medium.radius, x: Shadows.medium.x, y: Shadows.medium.y)
        }
    }
}

// MARK: - Live Now Section
private struct LiveNowSection: View {
    let performance: Performance
    let onViewMap: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // Section Title
            HStack {
                Text("Live Now")
                    .font(Typography.Heading.h4)
                    .foregroundColor(AppColors.textPrimary)
                
                Text("🎵")
                    .font(.title3)
                
                Spacer()
            }
            
            // Featured Live Performer Card
            FeaturedPerformerCard(
                performance: performance,
                onViewMap: onViewMap
            )
        }
    }
}

// MARK: - Featured Performer Card
private struct FeaturedPerformerCard: View {
    let performance: Performance
    let onViewMap: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // Card Content
            // Avatar with profile image support
            HStack(alignment: .top, spacing: Spacing.md) {
                AvatarView(
                    imageBase64: performance.performerProfileImageBase64,
                    name: performance.performerName,
                    size: 60
                )
                .background(Circle().fill(Color.white))
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.3), lineWidth: 2)
                )
                
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    // Name with fixed-position Live Indicator
                    HStack(spacing: Spacing.xs) {
                        Text(performance.performerName)
                            .font(Typography.Heading.h5)
                            .foregroundColor(.white)
                        
                        // Live indicator - only the dot, positioned right after name
                        Circle()
                            .fill(Color.red)
                            .frame(width: 8, height: 8)
                    }
                    
                    // Genre and Distance
                    HStack(spacing: Spacing.xs) {
                        Text(performance.genre?.rawValue ?? "Music")
                            .font(Typography.Body.medium)
                            .foregroundColor(.white.opacity(0.9))
                        
                        Text("•")
                            .foregroundColor(.white.opacity(0.7))
                        
                        if let distance = performance.distance {
                            Text("\(String(format: "%.1f", distance)) mi away")
                                .font(Typography.Body.medium)
                                .foregroundColor(.white.opacity(0.9))
                        }
                    }
                    
                    Spacer()
                        .frame(height: Spacing.sm)
                    
                    // View on Map Button
                    Button(action: onViewMap) {
                        Text("View on Map")
                            .font(Typography.Body.medium)
                            .fontWeight(.semibold)
                            .foregroundColor(AppColors.primary)
                            .padding(.horizontal, Spacing.md)
                            .padding(.vertical, Spacing.sm)
                            .background(Color.white)
                            .cornerRadius(20)
                    }
                }
                
                Spacer()
            }
            .padding(Spacing.md)
        }
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    AppColors.primary,
                    AppColors.primaryDark
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(12)
        .shadow(color: Shadows.medium.color, radius: Shadows.medium.radius, x: Shadows.medium.x, y: Shadows.medium.y)
    }
}

// MARK: - Following Section
private struct FollowingSection: View {
    let following: [User]
    let onViewAll: () -> Void
    let onSelectArtist: (User) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // Section Header
            HStack {
                Text("Following")
                    .font(Typography.Heading.h4)
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                Button(action: onViewAll) {
                    Text("See All")
                        .font(Typography.Body.medium)
                        .foregroundColor(AppColors.primary)
                }
            }
            
            // Following List
            if following.isEmpty {
                EmptyFollowingView()
            } else {
                VStack(spacing: 0) {
                    ForEach(following) { artist in
                        FollowingListItem(
                            name: artist.stageName ?? artist.displayName,
                            subtitle: artist.genre?.rawValue ?? "Musician",
                            imageBase64: artist.profileImageBase64,
                            isLive: false, // Would check from live performances
                            showFollowButton: false,
                            isFollowing: true,
                            onTap: {
                                onSelectArtist(artist)
                            },
                            onFollowTap: nil
                        )
                        
                        if artist.id != following.last?.id {
                            Divider()
                                .padding(.leading, Spacing.md + 48 + Spacing.md)
                        }
                    }
                }
                .background(AppColors.surface)
                .cornerRadius(12)
                .shadow(color: Shadows.small.color, radius: Shadows.small.radius, x: Shadows.small.x, y: Shadows.small.y)
            }
        }
    }
}

// MARK: - Empty Following View
private struct EmptyFollowingView: View {
    var body: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 48))
                .foregroundColor(AppColors.textTertiary)
            
            Text("No artists followed yet")
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
            
            Text("Discover artists and follow them to see their updates here")
                .font(Typography.Caption.large)
                .foregroundColor(AppColors.textTertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxl)
        .padding(.horizontal, Spacing.md)
    }
}

// MARK: - Preview
#Preview {
    NavigationView {
        ListenerHomeView(viewModel: DiscoveryViewModel())
            .environmentObject(NavigationCoordinator.shared)
    }
}
