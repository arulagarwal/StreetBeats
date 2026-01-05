//
//  PerformerHomeView.swift
//  StreetBeats
//
//  Home screen for performers showing stats and recent performances
//

import SwiftUI

struct PerformerHomeView: View {
    @StateObject private var viewModel = PerformerViewModel()
    @EnvironmentObject var coordinator: NavigationCoordinator
    @State private var showAllPerformances = false
    @State private var selectedPerformance: Performance?
    @State private var showPerformanceDetail = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    // Header Section
                    HeaderSection(userName: viewModel.userName)
                    
                    // Live Status / Go Live Button
                    if let activePerf = viewModel.activePerformance, activePerf.isLive {
                        // Currently Live - show resume button
                        CurrentlyLiveButton {
                            coordinator.switchTab(to: 1) // Go Live tab will show active performance
                        }
                        .padding(.horizontal, Spacing.md)
                    } else {
                        // Not Live - show Go Live button
                        GoLiveButton(isEnabled: viewModel.canGoLive) {
                            coordinator.switchTab(to: 1) // Go Live tab
                        }
                        .padding(.horizontal, Spacing.md)
                    }
                    
                    // Revenue Section
                    RevenueSection(
                        thisWeekRevenue: viewModel.thisWeekRevenue,
                        allTimeRevenue: viewModel.allTimeRevenue,
                        thisWeekChange: viewModel.thisWeekChange
                    )
                    
                    // Stats Section
                    StatsSection(
                        followers: viewModel.followersCount,
                        shows: viewModel.showsCount,
                        rating: viewModel.rating
                    )
                    
                    // Recent Performances Section
                    RecentPerformancesSection(
                        performances: viewModel.recentPerformances,
                        onViewAll: {
                            showAllPerformances = true
                        },
                        onSelectPerformance: { performance in
                            selectedPerformance = performance
                            showPerformanceDetail = true
                        }
                    )
                }
                .padding(.vertical, Spacing.lg)
            }
            .background(AppColors.surface)
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showAllPerformances) {
                AllPerformancesView(performances: viewModel.recentPerformances)
            }
            .navigationDestination(isPresented: $showPerformanceDetail) {
                if let performance = selectedPerformance {
                    PerformanceDetailView(performance: performance)
                }
            }
        }
        .task {
            await viewModel.loadHomeData()
        }
        .refreshable {
            await viewModel.refreshHomeData()
        }
    }
}

// MARK: - Currently Live Button
private struct CurrentlyLiveButton: View {
    let onTap: () -> Void
    @State private var isPulsing = false
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Spacing.sm) {
                // Pulsing red dot - wrapped in fixed frame to prevent layout shift
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 10, height: 10)
                        .scaleEffect(isPulsing ? 1.2 : 1.0)
                        .opacity(isPulsing ? 0.7 : 1.0)
                }
                .frame(width: 12, height: 12) // Fixed frame for animation
                
                Text("Currently Live")
                    .font(.system(size: 18, weight: .semibold))
                
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                LinearGradient(
                    gradient: Gradient(colors: [Color.red, Color.red.opacity(0.8)]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(16)
            .shadow(color: Color.red.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .onAppear {
            withAnimation(Animation.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
    }
}

// MARK: - Header Section
private struct HeaderSection: View {
    let userName: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Welcome Back!")
                .font(Typography.Heading.h2)
                .foregroundColor(AppColors.textPrimary)
            
            Text("Ready to perform?")
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.md)
    }
}

// MARK: - Revenue Section
private struct RevenueSection: View {
    let thisWeekRevenue: Double
    let allTimeRevenue: Double
    let thisWeekChange: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Revenue")
                .font(Typography.Heading.h4)
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, Spacing.md)
            
            HStack(spacing: Spacing.md) {
                // This Week Card
                RevenueCard(
                    period: "This Week",
                    amount: thisWeekRevenue,
                    previousAmount: nil
                )
                .frame(maxWidth: .infinity)
                
                // All Time Card
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text("All Time")
                        .font(Typography.Caption.large)
                        .foregroundColor(AppColors.textSecondary)
                    
                    Text(String(format: "$%.2f", allTimeRevenue))
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(AppColors.textPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.lg)
                .background(Color.white)
                .cornerRadius(16)
                .shadow(color: AppColors.shadow.opacity(0.1), radius: 8, x: 0, y: 2)
            }
            .padding(.horizontal, Spacing.md)
        }
    }
}

// MARK: - Stats Section
private struct StatsSection: View {
    let followers: Int
    let shows: Int
    let rating: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Your Stats")
                .font(Typography.Heading.h4)
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, Spacing.md)
            
            HStack(spacing: Spacing.md) {
                StatBox(value: formatNumber(followers), label: "Followers")
                StatBox(value: "\(shows)", label: "Shows")
                StatBox(value: String(format: "%.1f", rating), label: "Rating")
            }
            .padding(.horizontal, Spacing.md)
        }
    }
    
    private func formatNumber(_ number: Int) -> String {
        if number >= 1000 {
            return String(format: "%.1fK", Double(number) / 1000.0)
        }
        return "\(number)"
    }
}

// MARK: - Stat Box Component
private struct StatBox: View {
    let value: String
    let label: String
    
    var body: some View {
        VStack(spacing: Spacing.xs) {
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.textPrimary)
            
            Text(label)
                .font(Typography.Caption.large)
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.md)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: AppColors.shadow.opacity(0.1), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Recent Performances Section
private struct RecentPerformancesSection: View {
    let performances: [Performance]
    let onViewAll: () -> Void
    let onSelectPerformance: (Performance) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Text("Recent Performances")
                    .font(Typography.Heading.h4)
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                Button(action: onViewAll) {
                    Text("View All")
                        .font(Typography.Body.small)
                        .foregroundColor(AppColors.primary)
                }
            }
            .padding(.horizontal, Spacing.md)
            
            if performances.isEmpty {
                EmptyPerformancesView()
            } else {
                VStack(spacing: Spacing.sm) {
                    ForEach(performances) { performance in
                        PerformanceListItem(
                            performance: performance,
                            onTap: { onSelectPerformance(performance) }
                        )
                    }
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }
}

// MARK: - Performance List Item
private struct PerformanceListItem: View {
    let performance: Performance
    let onTap: () -> Void
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd"
        return formatter.string(from: performance.startTime)
    }
    
    private var formattedDuration: String {
        guard let endTime = performance.endTime else {
            return "In Progress"
        }
        let duration = endTime.timeIntervalSince(performance.startTime)
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        return "\(hours)h \(minutes)m"
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Spacing.md) {
                Image(systemName: "location.fill")
                    .font(.title3)
                    .foregroundColor(AppColors.primary)
                    .frame(width: 40, height: 40)
                    .background(AppColors.primary.opacity(0.1))
                    .cornerRadius(8)
                
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(performance.address ?? "Unknown Location")
                        .font(Typography.Body.medium)
                        .foregroundColor(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    Text("\(formattedDate) • \(formattedDuration)")
                        .font(Typography.Caption.large)
                        .foregroundColor(AppColors.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: Spacing.xxs) {
                    Text(String(format: "$%.2f", performance.totalTips))
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(AppColors.success)
                    
                    Text("\(performance.viewerCount) listeners")
                        .font(Typography.Caption.small)
                        .foregroundColor(AppColors.textTertiary)
                }
            }
            .padding(Spacing.md)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: AppColors.shadow.opacity(0.1), radius: 8, x: 0, y: 2)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Empty State
private struct EmptyPerformancesView: View {
    var body: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "music.note.list")
                .font(.system(size: 48))
                .foregroundColor(AppColors.textTertiary)
            
            Text("No performances yet")
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
            
            Text("Tap 'Go Live' to start your first performance")
                .font(Typography.Caption.large)
                .foregroundColor(AppColors.textTertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxl)
        .padding(.horizontal, Spacing.md)
    }
}

// MARK: - All Performances View
struct AllPerformancesView: View {
    let performances: [Performance]
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPerformance: Performance?
    @State private var showDetail = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(AppColors.textPrimary)
                }
                
                Spacer()
                
                Text("All Performances")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                Text("\(performances.count)")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color.white)
            
            if performances.isEmpty {
                Spacer()
                Text("No performances yet")
                    .foregroundColor(AppColors.textSecondary)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: Spacing.sm) {
                        ForEach(performances) { performance in
                            Button(action: {
                                selectedPerformance = performance
                                showDetail = true
                            }) {
                                PerformanceRowView(performance: performance)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(Spacing.md)
                }
            }
        }
        .background(AppColors.surface)
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $showDetail) {
            if let performance = selectedPerformance {
                PerformanceDetailView(performance: performance)
            }
        }
    }
}

// MARK: - Performance Row View
private struct PerformanceRowView: View {
    let performance: Performance
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd, yyyy"
        return formatter.string(from: performance.startTime)
    }
    
    private var statusText: String {
        if performance.isLive {
            return "Live Now"
        } else if performance.endTime != nil {
            return "Completed"
        }
        return "In Progress"
    }
    
    private var statusColor: Color {
        if performance.isLive {
            return .red
        }
        return AppColors.success
    }
    
    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: "location.fill")
                .font(.title3)
                .foregroundColor(AppColors.primary)
                .frame(width: 44, height: 44)
                .background(AppColors.primary.opacity(0.1))
                .cornerRadius(10)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(performance.title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(AppColors.textPrimary)
                
                Text(performance.address ?? "Unknown Location")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    Text(formattedDate)
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textTertiary)
                    
                    Text("•")
                        .foregroundColor(AppColors.textTertiary)
                    
                    Text(statusText)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(statusColor)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(String(format: "$%.2f", performance.totalTips))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(AppColors.success)
                
                Text("\(performance.viewerCount) listeners")
                    .font(.system(size: 12))
                    .foregroundColor(AppColors.textTertiary)
            }
            
            Image(systemName: "chevron.right")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textTertiary)
        }
        .padding(Spacing.md)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: AppColors.shadow.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Performance Detail View
struct PerformanceDetailView: View {
    let performance: Performance
    @Environment(\.dismiss) private var dismiss
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM dd, yyyy"
        return formatter.string(from: performance.startTime)
    }
    
    private var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let start = formatter.string(from: performance.startTime)
        if let endTime = performance.endTime {
            let end = formatter.string(from: endTime)
            return "\(start) - \(end)"
        }
        return "\(start) - In Progress"
    }
    
    private var duration: String {
        let endTime = performance.endTime ?? Date()
        let interval = endTime.timeIntervalSince(performance.startTime)
        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes) minutes"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(AppColors.textPrimary)
                }
                
                Spacer()
                
                Text("Performance Details")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                Color.clear.frame(width: 20, height: 20)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color.white)
            
            ScrollView {
                VStack(spacing: 20) {
                    // Title Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text(performance.title)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(AppColors.textPrimary)
                        
                        if let description = performance.description {
                            Text(description)
                                .font(.system(size: 14))
                                .foregroundColor(AppColors.textSecondary)
                        }
                        
                        if performance.isLive {
                            HStack {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 8, height: 8)
                                Text("LIVE NOW")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.red)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(16)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(16)
                    
                    // Stats
                    HStack(spacing: 16) {
                        PerformanceStatCard(title: "Tips", value: String(format: "$%.2f", performance.totalTips), color: AppColors.success)
                        PerformanceStatCard(title: "Listeners", value: "\(performance.viewerCount)", color: AppColors.primary)
                        PerformanceStatCard(title: "Duration", value: duration, color: AppColors.warning)
                    }
                    
                    // Details
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Details")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(AppColors.textPrimary)
                        
                        DetailRow(icon: "calendar", title: "Date", value: formattedDate)
                        DetailRow(icon: "clock", title: "Time", value: formattedTime)
                        DetailRow(icon: "location", title: "Location", value: performance.address ?? "Unknown")
                        if let genre = performance.genre {
                            DetailRow(icon: "music.note", title: "Genre", value: genre.rawValue)
                        }
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(16)
                }
                .padding(20)
            }
        }
        .background(AppColors.surface)
        .navigationBarHidden(true)
    }
}

// MARK: - Simple Stat Card for Performance Detail
private struct PerformanceStatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(color)
            
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.white)
        .cornerRadius(12)
    }
}

// MARK: - Detail Row
private struct DetailRow: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(AppColors.primary)
                .frame(width: 24)
            
            Text(title)
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
            
            Spacer()
            
            Text(value)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppColors.textPrimary)
        }
    }
}

// MARK: - Preview
#Preview {
    NavigationView {
        PerformerHomeView()
            .environmentObject(NavigationCoordinator.shared)
    }
}
