//
//  FollowingView.swift
//  StreetBeats
//
//  List of artists that the user follows - Connected to Firebase
//

import SwiftUI

struct FollowingView: View {
    @StateObject private var viewModel = ProfileViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var selectedArtist: Artist?
    @State private var showArtistProfile = false
    
    // Whether to show back button (false when used as a tab, true when presented as sheet)
    let showBackButton: Bool
    
    init(showBackButton: Bool = true) {
        self.showBackButton = showBackButton
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Search Bar
                searchBar
                
                // Following List
                if viewModel.followingArtists.isEmpty && !viewModel.isLoading {
                    emptyStateView
                } else if viewModel.isLoading {
                    loadingView
                } else {
                    followingList
                }
            }
            .background(AppColors.surface)
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showArtistProfile) {
                if let artist = selectedArtist {
                    ArtistProfileView(artist: artist)
                }
            }
        }
        .onAppear {
            viewModel.loadFollowingArtists()
        }
        .onChange(of: showArtistProfile) { isShowing in
            // Refresh when returning from artist profile
            if !isShowing {
                viewModel.loadFollowingArtists()
            }
        }
    }
}

// MARK: - View Components
extension FollowingView {
    
    private var headerView: some View {
        HStack {
            if showBackButton {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(AppColors.textPrimary)
                }
            } else {
                // Placeholder for alignment when no back button
                Color.clear.frame(width: 20, height: 20)
            }
            
            Spacer()
            
            Text("Following")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
            
            Spacer()
            
            Text("\(viewModel.followingArtists.count) artists")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color.white)
        .shadow(color: AppColors.shadow, radius: 1, x: 0, y: 1)
    }
    
    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16))
                .foregroundColor(AppColors.textSecondary)
            
            TextField("Search artists", text: $searchText)
                .font(.system(size: 16))
        }
        .padding(12)
        .background(AppColors.neutral100)
        .cornerRadius(10)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
    
    private var loadingView: some View {
        VStack {
            Spacer()
            ProgressView()
                .scaleEffect(1.2)
            Text("Loading...")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
                .padding(.top, 8)
            Spacer()
        }
    }
    
    private var followingList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(filteredArtists) { artist in
                    Button(action: {
                        selectedArtist = artist
                        showArtistProfile = true
                    }) {
                        FollowingArtistRow(artist: artist)
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Divider()
                        .padding(.leading, 88)
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: "person.2.slash")
                .font(.system(size: 60))
                .foregroundColor(AppColors.neutral300)
            
            Text("No Artists Followed")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
            
            Text("Discover and follow artists to see them here")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
            
            if showBackButton {
                Button(action: {
                    dismiss()
                }) {
                    Text("Discover Artists")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(AppColors.primary)
                        .cornerRadius(24)
                }
            }
            
            Spacer()
        }
        .padding(.horizontal, 40)
    }
    
    private var filteredArtists: [Artist] {
        if searchText.isEmpty {
            return viewModel.followingArtists
        } else {
            return viewModel.followingArtists.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.genre.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
}

// MARK: - Following Artist Row (No Follow Button - just navigation)
struct FollowingArtistRow: View {
    let artist: Artist
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar - using AvatarView for proper image support
            AvatarView(
                imageBase64: artist.profileImageBase64,
                name: artist.name,
                size: 56
            )
            
            // Artist Info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(artist.name)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(AppColors.textPrimary)
                    
                    if artist.isLive {
                        LiveIndicator(size: .small)
                    }
                }
                
                Text(artist.genre)
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                
                HStack(spacing: 16) {
                    Label("\(artist.followersCount)", systemImage: "person.2.fill")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textTertiary)
                    
                    Label("\(artist.showsCount) shows", systemImage: "music.note")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textTertiary)
                }
            }
            
            Spacer()
            
            // Chevron to indicate navigation
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppColors.textTertiary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// MARK: - Preview
struct FollowingView_Previews: PreviewProvider {
    static var previews: some View {
        FollowingView()
    }
}
