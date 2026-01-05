//
//  PerformanceStatsView.swift
//  StreetBeats
//
//  Screen showing detailed performance statistics and insights
//  Connected to Firebase via InsightsViewModel
//

import SwiftUI

struct PerformanceStatsView: View {
    @StateObject private var viewModel = InsightsViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                // Period Selector
                PeriodSelectorView(selectedPeriod: $viewModel.selectedPeriod)
                    .padding(.horizontal, Spacing.lg)
                
                if viewModel.isLoading && viewModel.insights == .empty {
                    LoadingStateView()
                } else {
                    // Overview Section
                    OverviewSection(
                        totalRevenue: viewModel.totalRevenue,
                        revenueGrowth: viewModel.revenueGrowth,
                        totalShows: viewModel.totalShows,
                        showsThisMonth: viewModel.showsThisMonth
                    )
                    
                    // Quick Stats Grid
                    QuickStatsGrid(stats: viewModel.summaryStats)
                    
                    // Revenue Chart Section
                    if !viewModel.insights.revenueByDay.isEmpty {
                        RevenueChartSection(dailyRevenue: viewModel.insights.revenueByDay)
                    }
                    
                    // Top Locations Section
                    if !viewModel.topLocations.isEmpty {
                        TopLocationsSection(locations: viewModel.topLocations)
                    }
                    
                    // Top Supporters Section
                    if !viewModel.insights.topTippers.isEmpty {
                        TopSupportersSection(tippers: viewModel.insights.topTippers)
                    }
                    
                    // Smart Insights Section (New AI-powered insights)
                    if viewModel.hasInsights {
                        SmartInsightsSection(
                            insights: viewModel.filteredInsights,
                            featuredInsights: viewModel.featuredInsights,
                            availableCategories: viewModel.availableCategories,
                            selectedCategory: viewModel.selectedInsightCategory,
                            onCategoryTap: { category in
                                viewModel.toggleCategory(category)
                            }
                        )
                    }
                    
                    // Legacy Insights Section (Basic stats)
                    InsightsSection(
                        averageDuration: viewModel.averageDuration,
                        averageListeners: viewModel.averageListeners,
                        tipGrowth: viewModel.tipGrowth,
                        bestDayInsight: viewModel.bestDayInsight,
                        bestHourInsight: viewModel.bestHourInsight,
                        topLocationInsight: viewModel.topLocationInsight
                    )
                    
                    // Recent Activity Section
                    if !viewModel.insights.recentTips.isEmpty {
                        RecentTipsSection(tips: viewModel.insights.recentTips)
                    }
                }
            }
            .padding(.vertical, Spacing.lg)
        }
        .background(AppColors.surface)
        .navigationTitle("Stats")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await viewModel.refreshStatsData()
        }
        .task {
            await viewModel.loadInsights()
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "An error occurred")
        }
    }
}

// MARK: - Period Selector

private struct PeriodSelectorView: View {
    @Binding var selectedPeriod: InsightsPeriod
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                ForEach(InsightsPeriod.allCases) { period in
                    PeriodChip(
                        title: period.rawValue,
                        isSelected: selectedPeriod == period
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedPeriod = period
                        }
                    }
                }
            }
        }
    }
}

private struct PeriodChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typography.Body.small)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .white : AppColors.textSecondary)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.sm)
                .background(isSelected ? AppColors.primary : AppColors.neutral100)
                .cornerRadius(20)
        }
    }
}

// MARK: - Loading State

private struct LoadingStateView: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
            ProgressView()
                .scaleEffect(1.2)
            Text("Loading insights...")
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxxl)
    }
}

// MARK: - Overview Section
private struct OverviewSection: View {
    let totalRevenue: Double
    let revenueGrowth: Double
    let totalShows: Int
    let showsThisMonth: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Overview")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, Spacing.lg)
            
            HStack(spacing: Spacing.md) {
                RevenueOverviewCard(
                    amount: totalRevenue,
                    growth: revenueGrowth
                )
                
                ShowsOverviewCard(
                    totalShows: totalShows,
                    thisMonth: showsThisMonth
                )
            }
            .padding(.horizontal, Spacing.lg)
        }
    }
}

// MARK: - Revenue Overview Card
private struct RevenueOverviewCard: View {
    let amount: Double
    let growth: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Total Revenue")
                .font(Typography.Body.small)
                .foregroundColor(.white.opacity(0.9))
            
            Text(String(format: "$%.0f", amount))
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            HStack(spacing: Spacing.xxs) {
                Image(systemName: growth >= 0 ? "arrow.up.right" : "arrow.down.right")
                    .font(.caption2)
                Text(String(format: "%@%.0f%% this period", growth >= 0 ? "+" : "", growth))
                    .font(Typography.Caption.small)
            }
            .foregroundColor(.white.opacity(0.9))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.lg)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [AppColors.primary, AppColors.primaryDark]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(16)
        .shadow(color: AppColors.primary.opacity(0.3), radius: 12, x: 0, y: 4)
    }
}

// MARK: - Shows Overview Card
private struct ShowsOverviewCard: View {
    let totalShows: Int
    let thisMonth: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Shows")
                .font(Typography.Body.small)
                .foregroundColor(AppColors.textSecondary)
            
            Text("\(totalShows)")
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.textPrimary)
            
            Text("\(thisMonth) this period")
                .font(Typography.Caption.large)
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.lg)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: AppColors.shadow.opacity(0.1), radius: 8, x: 0, y: 2)
    }
}


// MARK: - Quick Stats Grid

private struct QuickStatsGrid: View {
    let stats: [SummaryStat]
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("At a Glance")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, Spacing.lg)
            
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: Spacing.sm),
                GridItem(.flexible(), spacing: Spacing.sm)
            ], spacing: Spacing.sm) {
                ForEach(stats) { stat in
                    QuickStatCard(stat: stat)
                }
            }
            .padding(.horizontal, Spacing.lg)
        }
    }
}

private struct QuickStatCard: View {
    let stat: SummaryStat
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Image(systemName: stat.icon)
                    .font(.caption)
                    .foregroundColor(colorForName(stat.color))
                
                Spacer()
                
                if let trend = stat.trend, let trendValue = stat.trendValue {
                    HStack(spacing: 2) {
                        Image(systemName: trend.icon)
                            .font(.system(size: 10))
                        Text(trendValue)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundColor(trend.isPositive ? AppColors.success : AppColors.error)
                }
            }
            
            Text(stat.value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.textPrimary)
            
            Text(stat.title)
                .font(Typography.Caption.small)
                .foregroundColor(AppColors.textSecondary)
        }
        .padding(Spacing.md)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: AppColors.shadow.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    private func colorForName(_ name: String) -> Color {
        switch name {
        case "primary": return AppColors.primary
        case "secondary": return AppColors.secondary
        case "success": return AppColors.success
        case "warning": return AppColors.warning
        case "error": return AppColors.error
        default: return AppColors.primary
        }
    }
}

// MARK: - Revenue Chart Section

private struct RevenueChartSection: View {
    let dailyRevenue: [DailyRevenue]
    
    private var maxAmount: Double {
        dailyRevenue.map { $0.amount }.max() ?? 1
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Revenue Trend")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, Spacing.lg)
            
            VStack(alignment: .leading, spacing: Spacing.sm) {
                // Simple bar chart
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 4) {
                        ForEach(dailyRevenue.suffix(14)) { day in
                            VStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(day.amount > 0 ? AppColors.primary : AppColors.neutral200)
                                    .frame(width: 20, height: max(4, CGFloat(day.amount / maxAmount) * 80))
                                
                                Text(day.dayOfWeek)
                                    .font(.system(size: 8))
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }
                    }
                    .padding(.horizontal, Spacing.md)
                }
                
                // Summary
                HStack {
                    VStack(alignment: .leading) {
                        Text("Period Total")
                            .font(Typography.Caption.small)
                            .foregroundColor(AppColors.textSecondary)
                        Text(String(format: "$%.0f", dailyRevenue.reduce(0) { $0 + $1.amount }))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(AppColors.textPrimary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        Text("Best Day")
                            .font(Typography.Caption.small)
                            .foregroundColor(AppColors.textSecondary)
                        if let best = dailyRevenue.max(by: { $0.amount < $1.amount }) {
                            Text(String(format: "$%.0f", best.amount))
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(AppColors.success)
                        }
                    }
                }
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.sm)
            }
            .padding(.vertical, Spacing.md)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: AppColors.shadow.opacity(0.08), radius: 8, x: 0, y: 2)
            .padding(.horizontal, Spacing.lg)
        }
    }
}

// MARK: - Top Locations Section
private struct TopLocationsSection: View {
    let locations: [LocationStats]
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Top Locations")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, Spacing.lg)
            
            VStack(spacing: Spacing.sm) {
                ForEach(locations.prefix(5)) { location in
                    LocationStatCard(location: location)
                }
            }
            .padding(.horizontal, Spacing.lg)
        }
    }
}

// MARK: - Location Stat Card
private struct LocationStatCard: View {
    let location: LocationStats
    
    var body: some View {
        HStack(spacing: Spacing.md) {
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.1))
                    .frame(width: 56, height: 56)
                
                Image(systemName: "location.fill")
                    .font(.title2)
                    .foregroundColor(AppColors.primary)
            }
            
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(location.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                    .lineLimit(1)
                
                Text("\(location.performanceCount) performances")
                    .font(Typography.Body.small)
                    .foregroundColor(AppColors.textSecondary)
            }
            
            Spacer()
            
            Text(String(format: "$%.0f", location.totalEarnings))
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.primary)
        }
        .padding(Spacing.md)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: AppColors.shadow.opacity(0.08), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Top Supporters Section

private struct TopSupportersSection: View {
    let tippers: [TipperInsight]
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Text("Top Supporters")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                Text("\(tippers.count) unique")
                    .font(Typography.Caption.large)
                    .foregroundColor(AppColors.textSecondary)
            }
            .padding(.horizontal, Spacing.lg)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.md) {
                    ForEach(tippers.prefix(5)) { tipper in
                        SupporterCard(tipper: tipper)
                    }
                }
                .padding(.horizontal, Spacing.lg)
            }
        }
    }
}

private struct SupporterCard: View {
    let tipper: TipperInsight
    
    var body: some View {
        VStack(spacing: Spacing.sm) {
            // Avatar with optional star badge for top supporter
            ZStack {
                AvatarView(
                    imageBase64: tipper.profileImageBase64,
                    name: tipper.displayName,
                    size: 56
                )
                .overlay(
                    Group {
                        if tipper.isTopSupporter {
                            Circle()
                                .fill(LinearGradient(colors: [AppColors.warning, AppColors.warning.opacity(0.7)], startPoint: .top, endPoint: .bottom))
                                .frame(width: 56, height: 56)
                                .opacity(0.15)
                        }
                    }
                )
                
                if tipper.isTopSupporter {
                    Image(systemName: "star.fill")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.warning)
                        .offset(x: 20, y: -20)
                }
            }
            
            Text(tipper.displayName)
                .font(Typography.Body.small)
                .foregroundColor(AppColors.textPrimary)
                .lineLimit(1)
            
            Text(String(format: "$%.0f", tipper.totalTipped))
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(AppColors.primary)
            
            Text("\(tipper.tipCount) tips")
                .font(Typography.Caption.small)
                .foregroundColor(AppColors.textTertiary)
        }
        .frame(width: 100)
        .padding(Spacing.md)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: AppColors.shadow.opacity(0.08), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Smart Insights Section

private struct SmartInsightsSection: View {
    let insights: [SmartInsight]
    let featuredInsights: [SmartInsight]
    let availableCategories: [InsightCategory]
    let selectedCategory: InsightCategory?
    let onCategoryTap: (InsightCategory) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // Header
            HStack(spacing: Spacing.xs) {
                Image(systemName: "sparkles")
                    .font(.title3)
                    .foregroundColor(AppColors.primary)
                
                Text("Smart Insights")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                if !insights.isEmpty {
                    Text("\(insights.count)")
                        .font(Typography.Caption.large)
                        .foregroundColor(.white)
                        .padding(.horizontal, Spacing.sm)
                        .padding(.vertical, Spacing.xxs)
                        .background(AppColors.primary)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, Spacing.lg)
            
            // Category Filter Pills
            if availableCategories.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.sm) {
                        CategoryPill(
                            title: "All",
                            isSelected: selectedCategory == nil,
                            action: { onCategoryTap(selectedCategory ?? .revenue) }
                        )
                        
                        ForEach(availableCategories, id: \.self) { category in
                            CategoryPill(
                                title: category.rawValue,
                                icon: category.icon,
                                isSelected: selectedCategory == category,
                                action: { onCategoryTap(category) }
                            )
                        }
                    }
                    .padding(.horizontal, Spacing.lg)
                }
            }
            
            // Featured Insights (if no filter)
            if selectedCategory == nil && !featuredInsights.isEmpty {
                VStack(spacing: Spacing.sm) {
                    ForEach(featuredInsights) { insight in
                        FeaturedInsightCard(insight: insight)
                    }
                }
                .padding(.horizontal, Spacing.lg)
            }
            
            // All/Filtered Insights
            if !insights.isEmpty {
                let displayInsights = selectedCategory == nil ? 
                    insights.filter { !featuredInsights.contains($0) } : 
                    insights
                
                if !displayInsights.isEmpty {
                    VStack(spacing: Spacing.sm) {
                        ForEach(displayInsights) { insight in
                            SmartInsightCard(insight: insight)
                        }
                    }
                    .padding(.horizontal, Spacing.lg)
                }
            }
        }
    }
}

// MARK: - Category Filter Pill

private struct CategoryPill: View {
    let title: String
    var icon: String? = nil
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xxs) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.caption)
                }
                Text(title)
                    .font(Typography.Body.small)
                    .fontWeight(isSelected ? .semibold : .regular)
            }
            .foregroundColor(isSelected ? .white : AppColors.textSecondary)
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(isSelected ? AppColors.primary : AppColors.neutral100)
            .cornerRadius(20)
        }
    }
}

// MARK: - Featured Insight Card

private struct FeaturedInsightCard: View {
    let insight: SmartInsight
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // Header with icon and type
            HStack(spacing: Spacing.sm) {
                ZStack {
                    Circle()
                        .fill(insightColor.opacity(0.15))
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: insight.type.icon)
                        .font(.system(size: 18))
                        .foregroundColor(insightColor)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(insight.title)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(AppColors.textPrimary)
                    
                    Text(insight.category.rawValue)
                        .font(Typography.Caption.small)
                        .foregroundColor(AppColors.textTertiary)
                }
                
                Spacer()
                
                // Trend indicator if available
                if let trend = insight.trend {
                    TrendBadge(trend: trend)
                }
            }
            
            // Message
            Text(insight.message)
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            
            // Metric if available
            if let metric = insight.metric {
                MetricDisplay(metric: metric)
            }
            
            // Recommendation
            if let recommendation = insight.recommendation {
                HStack(alignment: .top, spacing: Spacing.sm) {
                    Image(systemName: "lightbulb.fill")
                        .font(.caption)
                        .foregroundColor(AppColors.warning)
                    
                    Text(recommendation)
                        .font(Typography.Caption.large)
                        .foregroundColor(AppColors.textSecondary)
                        .italic()
                }
                .padding(Spacing.sm)
                .background(AppColors.warning.opacity(0.1))
                .cornerRadius(8)
            }
            
            // Action button if available
            if let actionLabel = insight.actionLabel {
                Button(action: {}) {
                    Text(actionLabel)
                        .font(Typography.Body.small)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.sm)
                        .background(AppColors.primary)
                        .cornerRadius(8)
                }
            }
        }
        .padding(Spacing.lg)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    insightColor.opacity(0.05),
                    Color.white
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(insightColor.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: AppColors.shadow.opacity(0.1), radius: 8, x: 0, y: 4)
    }
    
    private var insightColor: Color {
        switch insight.type {
        case .milestone: return AppColors.warning
        case .opportunity: return AppColors.primary
        case .warning: return AppColors.error
        case .tip: return AppColors.info
        case .celebration: return AppColors.success
        case .pattern: return AppColors.secondary
        case .comparison: return AppColors.primary
        }
    }
}

// MARK: - Smart Insight Card (Compact)

private struct SmartInsightCard: View {
    let insight: SmartInsight
    
    var body: some View {
        HStack(spacing: Spacing.md) {
            // Icon
            ZStack {
                Circle()
                    .fill(insightColor.opacity(0.15))
                    .frame(width: 44, height: 44)
                
                Image(systemName: insight.type.icon)
                    .font(.system(size: 18))
                    .foregroundColor(insightColor)
            }
            
            // Content
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(insight.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                    .lineLimit(1)
                
                Text(insight.message)
                    .font(Typography.Caption.large)
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(2)
            }
            
            Spacer()
            
            // Trend or chevron
            if let trend = insight.trend {
                Image(systemName: trend.icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(trend.isPositive ? AppColors.success : AppColors.error)
            } else {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
        .padding(Spacing.md)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: AppColors.shadow.opacity(0.06), radius: 4, x: 0, y: 2)
    }
    
    private var insightColor: Color {
        switch insight.type {
        case .milestone: return AppColors.warning
        case .opportunity: return AppColors.primary
        case .warning: return AppColors.error
        case .tip: return AppColors.info
        case .celebration: return AppColors.success
        case .pattern: return AppColors.secondary
        case .comparison: return AppColors.primary
        }
    }
}

// MARK: - Trend Badge

private struct TrendBadge: View {
    let trend: TrendDirection
    
    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: trend.icon)
                .font(.system(size: 10, weight: .bold))
            
            if trend != .neutral {
                Text(trend.isPositive ? "Up" : "Down")
                    .font(.system(size: 10, weight: .semibold))
            }
        }
        .foregroundColor(trend.isPositive ? AppColors.success : (trend == .neutral ? AppColors.textTertiary : AppColors.error))
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.xxs)
        .background(
            (trend.isPositive ? AppColors.success : (trend == .neutral ? AppColors.neutral200 : AppColors.error))
                .opacity(0.15)
        )
        .cornerRadius(12)
    }
}

// MARK: - Metric Display

private struct MetricDisplay: View {
    let metric: InsightMetric
    
    var body: some View {
        HStack(spacing: Spacing.lg) {
            VStack(alignment: .leading, spacing: 2) {
                Text(metric.value)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.textPrimary)
                
                Text(metric.label)
                    .font(Typography.Caption.small)
                    .foregroundColor(AppColors.textTertiary)
            }
            
            if let change = metric.changePercent {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 2) {
                        Image(systemName: change >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.system(size: 12, weight: .semibold))
                        
                        Text(String(format: "%@%.0f%%", change >= 0 ? "+" : "", change))
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundColor(change >= 0 ? AppColors.success : AppColors.error)
                    
                    if let previous = metric.previousValue {
                        Text("vs \(previous)")
                            .font(Typography.Caption.small)
                            .foregroundColor(AppColors.textTertiary)
                    }
                }
            }
        }
        .padding(Spacing.md)
        .background(AppColors.neutral50)
        .cornerRadius(12)
    }
}


// MARK: - Insights Section
private struct InsightsSection: View {
    let averageDuration: String
    let averageListeners: Int
    let tipGrowth: Double
    let bestDayInsight: String
    let bestHourInsight: String
    let topLocationInsight: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: "lightbulb.fill")
                    .font(.title3)
                    .foregroundColor(AppColors.warning)
                
                Text("Insights")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
            }
            .padding(.horizontal, Spacing.lg)
            
            VStack(alignment: .leading, spacing: Spacing.md) {
                InsightRow(
                    icon: "clock.fill",
                    color: AppColors.primary,
                    text: "Your average performance duration is \(averageDuration)"
                )
                
                InsightRow(
                    icon: "person.2.fill",
                    color: AppColors.secondary,
                    text: "You average \(averageListeners) listeners per performance"
                )
                
                if tipGrowth != 0 {
                    InsightRow(
                        icon: tipGrowth >= 0 ? "arrow.up.circle.fill" : "arrow.down.circle.fill",
                        color: tipGrowth >= 0 ? AppColors.success : AppColors.error,
                        text: tipGrowth >= 0 ? 
                            "Your tips are up \(String(format: "%.0f%%", tipGrowth)) from last period!" :
                            "Tips are down \(String(format: "%.0f%%", abs(tipGrowth))) from last period"
                    )
                }
                
                Divider()
                    .padding(.vertical, Spacing.xs)
                
                InsightRow(
                    icon: "calendar",
                    color: AppColors.info,
                    text: bestDayInsight
                )
                
                InsightRow(
                    icon: "clock",
                    color: AppColors.warning,
                    text: bestHourInsight
                )
                
                InsightRow(
                    icon: "mappin.circle.fill",
                    color: AppColors.success,
                    text: topLocationInsight
                )
            }
            .padding(Spacing.lg)
            .background(Color.white)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(AppColors.warning.opacity(0.3), lineWidth: 2)
            )
            .padding(.horizontal, Spacing.lg)
        }
    }
}

// MARK: - Insight Row
private struct InsightRow: View {
    let icon: String
    let color: Color
    let text: String
    
    init(icon: String = "circle.fill", color: Color = AppColors.primary, text: String) {
        self.icon = icon
        self.color = color
        self.text = text
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(color)
                .frame(width: 20)
            
            Text(text)
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Recent Tips Section

private struct RecentTipsSection: View {
    let tips: [Tip]
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Recent Tips")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, Spacing.lg)
            
            VStack(spacing: Spacing.xs) {
                ForEach(tips.prefix(5)) { tip in
                    RecentTipRow(tip: tip)
                }
            }
            .padding(.horizontal, Spacing.lg)
        }
    }
}

private struct RecentTipRow: View {
    let tip: Tip
    
    var body: some View {
        HStack(spacing: Spacing.md) {
            // Sender Avatar using AvatarView
            AvatarView(
                imageBase64: tip.senderProfileImageBase64,
                name: tip.senderName,
                size: 40
            )
            
            VStack(alignment: .leading, spacing: 2) {
                Text(tip.senderName)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textPrimary)
                
                Text(formatDate(tip.timestamp))
                    .font(Typography.Caption.small)
                    .foregroundColor(AppColors.textTertiary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "+$%.0f", tip.amount))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(AppColors.success)
                
                if let message = tip.message, !message.isEmpty {
                    Image(systemName: "message.fill")
                        .font(.system(size: 10))
                        .foregroundColor(AppColors.textTertiary)
                }
            }
        }
        .padding(Spacing.md)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: AppColors.shadow.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Empty State

private struct EmptyInsightsView: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 60))
                .foregroundColor(AppColors.textTertiary)
            
            Text("No Data Yet")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Text("Start performing to see your insights and analytics here.")
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.xl)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxxl)
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        PerformanceStatsView()
    }
}
