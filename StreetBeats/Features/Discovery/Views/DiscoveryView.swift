//
//  DiscoveryView.swift
//  StreetBeats
//
//  Discovery view showing all musicians - Listeners can browse and tap to view profiles
//

import SwiftUI
import Combine

struct DiscoveryView: View {
    @StateObject private var viewModel = DiscoveryListViewModel()
    @State private var searchText = ""
    @State private var selectedArtist: Artist?
    @State private var showArtistProfile = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Search Bar
                searchBar
                
                // Musicians List
                if viewModel.isLoading && viewModel.musicians.isEmpty {
                    loadingView
                } else if viewModel.musicians.isEmpty {
                    emptyStateView
                } else {
                    musiciansList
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
            viewModel.loadMusicians()
        }
        .onChange(of: showArtistProfile) { isShowing in
            // Refresh when returning from artist profile
            if !isShowing {
                Task {
                    await viewModel.refreshMusicians()
                }
            }
        }
        .refreshable {
            await viewModel.refreshMusicians()
        }
    }
}

// MARK: - View Components
extension DiscoveryView {
    
    private var headerView: some View {
        HStack {
            Text("Musicians")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Spacer()
            
            Text("\(viewModel.musicians.count) artists")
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
            Text("Loading artists...")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
                .padding(.top, 8)
            Spacer()
        }
    }
    
    private var musiciansList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(filteredMusicians) { artist in
                    Button(action: {
                        selectedArtist = artist
                        showArtistProfile = true
                    }) {
                        DiscoveryArtistRow(artist: artist)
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
            
            Image(systemName: "music.mic")
                .font(.system(size: 60))
                .foregroundColor(AppColors.neutral300)
            
            Text("No Artists Found")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
            
            Text("Check back later for new performers")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
            
            Spacer()
        }
        .padding(.horizontal, 40)
    }
    
    private var filteredMusicians: [Artist] {
        if searchText.isEmpty {
            return viewModel.musicians
        } else {
            return viewModel.musicians.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.genre.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
}

// MARK: - Discovery Artist Row (No Follow Button)
struct DiscoveryArtistRow: View {
    let artist: Artist
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar with profile image support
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

// MARK: - ViewModel for Discovery
@MainActor
class DiscoveryListViewModel: ObservableObject {
    @Published var musicians: [Artist] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let firestoreService = FirestoreService.shared
    
    func loadMusicians() {
        guard musicians.isEmpty else { return }
        
        isLoading = true
        
        Task {
            do {
                let users = try await firestoreService.getMusicians(limit: 100)
                
                await MainActor.run {
                    self.musicians = users.map { user in
                        Artist(
                            id: user.id,
                            name: user.stageName ?? user.displayName,
                            genre: user.genre?.rawValue ?? "Music",
                            instrument: "Various",
                            bio: user.bio ?? "",
                            profileImageBase64: user.profileImageBase64,
                            followersCount: user.followerCount ?? 0,
                            showsCount: 0,
                            tipsReceived: self.formatCurrency(user.totalEarnings ?? 0),
                            isLive: false,
                            currentLocation: nil
                        )
                    }
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }
    
    func refreshMusicians() async {
        isLoading = true
        musicians = []
        
        do {
            let users = try await firestoreService.getMusicians(limit: 100)
            
            self.musicians = users.map { user in
                Artist(
                    id: user.id,
                    name: user.stageName ?? user.displayName,
                    genre: user.genre?.rawValue ?? "Music",
                    instrument: "Various",
                    bio: user.bio ?? "",
                    profileImageBase64: user.profileImageBase64,
                    followersCount: user.followerCount ?? 0,
                    showsCount: 0,
                    tipsReceived: formatCurrency(user.totalEarnings ?? 0),
                    isLive: false,
                    currentLocation: nil
                )
            }
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    private func formatCurrency(_ amount: Double) -> String {
        if amount >= 1000 {
            return String(format: "$%.1fK", amount / 1000.0)
        }
        return String(format: "$%.0f", amount)
    }
}

// MARK: - Preview
struct DiscoveryView_Previews: PreviewProvider {
    static var previews: some View {
        DiscoveryView()
    }
}
