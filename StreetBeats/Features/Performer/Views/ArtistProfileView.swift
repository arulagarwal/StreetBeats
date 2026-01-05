//
//  ArtistProfileView.swift
//  StreetBeats
//
//  Artist/Performer profile view
//

import SwiftUI

struct ArtistProfileView: View {
    let initialArtist: Artist
    @Environment(\.dismiss) private var dismiss
    @State private var isFollowing = false
    @State private var isLoadingFollow = false
    @State private var showTipView = false
    
    // Mutable artist data that can be refreshed
    @State private var artistName: String = ""
    @State private var artistGenre: String = ""
    @State private var artistBio: String = ""
    @State private var followerCount: Int = 0
    @State private var tipsReceived: String = "$0"
    @State private var showsCount: Int = 0
    @State private var isLive: Bool = false
    @State private var currentLocation: String? = nil
    @State private var profileImageBase64: String? = nil
    
    private let firestoreService = FirestoreService.shared
    
    init(artist: Artist) {
        self.initialArtist = artist
    }
    
    // For preview and testing
    init() {
        self.initialArtist = Artist(
            id: "1",
            name: "Sarah Martinez",
            genre: "Acoustic Guitar & Vocals",
            instrument: "",
            bio: "Singer-songwriter performing original songs and covers. Love connecting with people through music.",
            profileImageBase64: nil,
            followersCount: 2400,
            showsCount: 47,
            tipsReceived: "$1.2K",
            isLive: true,
            currentLocation: "Boston Common"
        )
    }
    
    private func loadArtistData() {
        // Set initial values from passed artist
        artistName = initialArtist.name
        artistGenre = initialArtist.genre
        artistBio = initialArtist.bio
        followerCount = initialArtist.followersCount
        tipsReceived = initialArtist.tipsReceived
        showsCount = initialArtist.showsCount
        isLive = initialArtist.isLive
        currentLocation = initialArtist.currentLocation
        profileImageBase64 = initialArtist.profileImageBase64
        
        // Fetch fresh data from Firestore
        Task {
            await refreshArtistData()
            await checkFollowStatus()
        }
    }
    
    private func checkFollowStatus() async {
        guard let currentUser = AppState.shared.currentUser else { return }
        
        do {
            let following = try await firestoreService.isFollowing(
                followerId: currentUser.id,
                performerId: initialArtist.id
            )
            await MainActor.run {
                isFollowing = following
            }
        } catch {
            print("[ArtistProfileView] Error checking follow status: \(error)")
        }
    }
    
    private func toggleFollow() {
        guard let currentUser = AppState.shared.currentUser else { return }
        guard !isLoadingFollow else { return }
        
        isLoadingFollow = true
        let wasFollowing = isFollowing
        
        // Optimistic UI update
        isFollowing.toggle()
        followerCount += isFollowing ? 1 : -1
        
        Task {
            do {
                if wasFollowing {
                    // Unfollow
                    try await firestoreService.unfollowPerformer(
                        followerId: currentUser.id,
                        performerId: initialArtist.id
                    )
                    print("[ArtistProfileView] Successfully unfollowed \(initialArtist.name)")
                } else {
                    // Follow
                    try await firestoreService.followPerformer(
                        followerId: currentUser.id,
                        performerId: initialArtist.id
                    )
                    print("[ArtistProfileView] Successfully followed \(initialArtist.name)")
                }
                
                // Refresh to get accurate count from Firestore
                await refreshArtistData()
                
            } catch {
                print("[ArtistProfileView] Error toggling follow: \(error)")
                // Revert optimistic update on error
                await MainActor.run {
                    isFollowing = wasFollowing
                    followerCount += wasFollowing ? 1 : -1
                }
            }
            
            await MainActor.run {
                isLoadingFollow = false
            }
        }
    }
    
    private func refreshArtistData() async {
        do {
            if let user = try await firestoreService.getUser(id: initialArtist.id) {
                await MainActor.run {
                    followerCount = user.followerCount ?? 0
                    tipsReceived = formatCurrency(user.totalEarnings ?? 0)
                    if let stageName = user.stageName {
                        artistName = stageName
                    }
                    if let bio = user.bio {
                        artistBio = bio
                    }
                    if let genre = user.genre {
                        artistGenre = genre.rawValue
                    }
                    // Update profile image if available
                    if let imageBase64 = user.profileImageBase64 {
                        profileImageBase64 = imageBase64
                    }
                }
            }
        } catch {
            print("[ArtistProfileView] Error refreshing artist data: \(error)")
        }
    }
    
    private func formatCurrency(_ amount: Double) -> String {
        if amount >= 1000 {
            return String(format: "$%.1fK", amount / 1000.0)
        }
        return String(format: "$%.0f", amount)
    }
    
    private var formattedFollowers: String {
        if followerCount >= 1000 {
            return String(format: "%.1fK", Double(followerCount) / 1000.0)
        }
        return "\(followerCount)"
    }
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            ScrollView {
                VStack(spacing: 0) {
                    ZStack(alignment: .topLeading) {
                        LinearGradient(
                            gradient: Gradient(colors: [AppColors.primary, AppColors.primaryLight]),
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 240)
                        
                        VStack(spacing: 0) {
                            Spacer()
                                .frame(height: 120)
                            
                            HStack(alignment: .bottom, spacing: 0) {
                                // Avatar with profile image support
                                AvatarView(
                                    imageBase64: profileImageBase64,
                                    name: artistName,
                                    size: 110
                                )
                                .background(Circle().fill(Color.white))
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .stroke(Color.white, lineWidth: 4)
                                )
                                .padding(.leading, 32)
                                .padding(.top, 50)
                                
                                Spacer()
                            }
                        }
                    }
                    .frame(height: 240)
                    
                    // White content area
                    VStack(spacing: 0) {
                        // Live Badge - centered, at the top of white section
                        if isLive {
                            HStack(spacing: 6) {
                                Circle()
                                .fill(Color.white)
                                    .frame(width: 8, height: 8)
                                
                                Text("LIVE NOW")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.red)
                            .cornerRadius(16)
                            .padding(.top, 6)
                        }
                        
                        // Artist name and genre
                        VStack(alignment: .leading, spacing: 6) {
                            Text(artistName)
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(AppColors.textPrimary)
                            
                            Text(artistGenre)
                                .font(.system(size: 16))
                                .foregroundColor(AppColors.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 32)
                        .padding(.top, isLive ? 12 : 18)
                        
                        // Stats Section
                        HStack(spacing: 0) {
                            StatColumn(value: formattedFollowers, label: "Followers")
                            
                            Divider()
                                .frame(height: 40)
                                .background(AppColors.neutral300)
                            
                            StatColumn(value: tipsReceived, label: "Tips")
                            
                            Divider()
                                .frame(height: 40)
                                .background(AppColors.neutral300)
                            
                            StatColumn(value: "\(showsCount)", label: "Shows")
                        }
                        .padding(.vertical, 20)
                        .padding(.horizontal, 32)
                        
                        // Action Buttons
                        HStack(spacing: 12) {
                            // Follow Button
                            Button(action: {
                                toggleFollow()
                            }) {
                                HStack(spacing: 8) {
                                    if isLoadingFollow {
                                        ProgressView()
                                            .scaleEffect(0.8)
                                            .tint(isFollowing ? AppColors.textSecondary : .white)
                                    }
                                    Text(isFollowing ? "Following" : "Follow")
                                        .font(.system(size: 18, weight: .semibold))
                                }
                                .foregroundColor(isFollowing ? AppColors.textSecondary : .white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(isFollowing ? AppColors.neutral300 : AppColors.primary)
                                .cornerRadius(27)
                            }
                            .disabled(isLoadingFollow)
                            
                            // Tip Button
                            Button(action: {
                                showTipView = true
                            }) {
                                Image(systemName: "dollarsign")
                                    .font(.system(size: 22, weight: .semibold))
                                    .foregroundColor(AppColors.primary)
                                    .frame(width: 54, height: 54)
                                    .background(Color.white)
                                    .overlay(
                                        Circle()
                                            .stroke(AppColors.neutral300, lineWidth: 2)
                                    )
                                    .clipShape(Circle())
                            }
                        }
                        .padding(.horizontal, 32)
                        
                        // About Section
                        VStack(alignment: .leading, spacing: 10) {
                            Text("About")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(AppColors.textPrimary)
                            
                            Text(artistBio)
                                .font(.system(size: 16))
                                .foregroundColor(AppColors.textSecondary)
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 32)
                        .padding(.top, 24)
                        
                        // Performing Location (if live)
                        if isLive, let location = currentLocation {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 8) {
                                    Image(systemName: "location.fill")
                                        .font(.system(size: 16))
                                        .foregroundColor(Color.red)
                                    
                                    Text("Performing at")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(AppColors.textPrimary)
                                }
                                
                                Text(location + ", near the fountain")
                                    .font(.system(size: 16))
                                    .foregroundColor(AppColors.textPrimary)
                                    .padding(.top, 4)
                                
                                Button(action: {
                                    // Open maps
                                }) {
                                    HStack(spacing: 6) {
                                        Text("Get Directions")
                                            .font(.system(size: 16, weight: .medium))
                                        
                                        Image(systemName: "arrow.right")
                                            .font(.system(size: 14, weight: .medium))
                                    }
                                    .foregroundColor(AppColors.primary)
                                }
                                .padding(.top, 6)
                            }
                            .padding(18)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AppColors.primary.opacity(0.08))
                            .cornerRadius(16)
                            .padding(.horizontal, 32)
                            .padding(.top, 18)
                        }
                        
                        Spacer(minLength: 40)
                    }
                    .background(Color.white)
                }
            }
            .ignoresSafeArea(edges: .top)
            
            // Navigation Bar - overlay on top
            VStack {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(.white)
                            .frame(width: 46, height: 46)
                            .background(Color.white.opacity(0.25))
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    // More options button (shown as circle in design)
                    Button(action: {}) {
                        Circle()
                            .fill(Color.white.opacity(0.25))
                            .frame(width: 46, height: 46)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.top, 12)
                
                Spacer()
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showTipView, onDismiss: {
            // Refresh artist data when tip sheet is dismissed
            Task {
                await refreshArtistData()
            }
        }) {
            TipPaymentView(artist: initialArtist)
        }
        .onAppear {
            loadArtistData()
        }
    }
}

// MARK: - Stat Column Component
struct StatColumn: View {
    let value: String
    let label: String
    
    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Text(label)
                .font(.system(size: 15))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Preview
struct ArtistProfileView_Previews: PreviewProvider {
    static var previews: some View {
        ArtistProfileView()
    }
}
