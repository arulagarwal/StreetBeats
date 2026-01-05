//
//  LivePerformersList.swift
//  StreetBeats
//
//  List view showing all live performers
//

import SwiftUI

struct LivePerformersList: View {
    @StateObject private var viewModel = DiscoveryViewModel()
    @State private var showFilter = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Filter Bar
            HStack {
                // Search/Filter Button
                Button(action: { showFilter = true }) {
                    HStack {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                            .foregroundColor(AppColors.primary)
                        Text("Filter")
                            .font(Typography.Body.medium)
                            .foregroundColor(AppColors.primary)
                    }
                    .padding(.horizontal, Spacing.md)
                    .padding(.vertical, Spacing.sm)
                    .background(AppColors.primary.opacity(0.1))
                    .cornerRadius(20)
                }
                
                Spacer()
                
                // Live Count
                HStack(spacing: Spacing.xs) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                    
                    Text("\(viewModel.livePerformances.count) Live Now")
                        .font(Typography.Caption.large)
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(AppColors.surface)
            
            Divider()
            
            // Performers List
            if viewModel.isLoading {
                Spacer()
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: AppColors.primary))
                Spacer()
            } else if viewModel.livePerformances.isEmpty {
                EmptyLiveState()
            } else {
                ScrollView {
                    LazyVStack(spacing: Spacing.md) {
                        ForEach(viewModel.livePerformances) { performance in
                            PerformerCard(
                                name: performance.performerName,
                                genre: performance.genre?.rawValue ?? "Music",
                                followersCount: 0, // TODO: Get from user data
                                tipsReceived: performance.totalTips,
                                showsCount: 0, // TODO: Get from user data
                                imageURL: nil,
                                isLive: performance.isLive,
                                distance: performance.distance,
                                onTap: {
                                    viewModel.viewOnMap(performance)
                                }
                            )
                        }
                    }
                    .padding(.horizontal, Spacing.md)
                    .padding(.vertical, Spacing.sm)
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $showFilter) {
            FilterView()
        }
        .task {
            await viewModel.loadData()
        }
        .refreshable {
            await viewModel.refreshData()
        }
    }
}


// MARK: - Empty State
private struct EmptyLiveState: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
            Spacer()
            
            Image(systemName: "music.note.list")
                .font(.system(size: 64))
                .foregroundColor(AppColors.textTertiary)
            
            Text("No live performances")
                .font(Typography.Heading.h4)
                .foregroundColor(AppColors.textPrimary)
            
            Text("Check back later for live street performances near you")
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.xxl)
            
            Spacer()
        }
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        LivePerformersList()
            .navigationTitle("Live Now")
            .navigationBarTitleDisplayMode(.inline)
    }
}
