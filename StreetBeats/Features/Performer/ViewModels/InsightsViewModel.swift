//
//  InsightsViewModel.swift
//  StreetBeats
//
//  ViewModel for Performer Insights/Stats Feature
//

import Foundation
import Combine
import SwiftUI

@MainActor
public class InsightsViewModel: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published public var isLoading = false
    @Published public var isRefreshing = false
    @Published public var errorMessage: String?
    @Published public var showError = false
    
    @Published public var selectedPeriod: InsightsPeriod = .month
    @Published public var insights: PerformerInsights = .empty
    @Published public var smartInsights: [SmartInsight] = []
    @Published public var selectedInsightCategory: InsightCategory? = nil
    
    // MARK: - Computed Properties - Overview
    
    public var totalRevenue: Double { insights.totalRevenue }
    
    public var revenueGrowth: Double { insights.revenueGrowthPercent }
    
    public var totalShows: Int { insights.totalPerformances }
    
    public var showsThisMonth: Int { insights.periodPerformances }
    
    public var formattedTotalRevenue: String {
        formatCurrency(insights.totalRevenue)
    }
    
    public var formattedPeriodRevenue: String {
        formatCurrency(insights.periodRevenue)
    }
    
    public var formattedAverageTip: String {
        formatCurrency(insights.averageTipAmount)
    }
    
    public var formattedLargestTip: String {
        formatCurrency(insights.largestTip)
    }
    
    // MARK: - Computed Properties - Locations
    
    public var topLocations: [LocationStats] {
        insights.topLocations.map { location in
            LocationStats(
                id: location.id,
                name: location.name,
                performanceCount: location.performanceCount,
                totalEarnings: location.totalRevenue,
                location: CLLocation(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude
                )
            )
        }
    }
    
    // MARK: - Computed Properties - Insights Text
    
    public var averageDuration: String {
        let duration = insights.averagePerformanceDuration
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
    
    public var averageListeners: Int {
        insights.averageViewersPerShow
    }
    
    public var tipGrowth: Double {
        insights.revenueGrowthPercent
    }
    
    // MARK: - Computed Properties - Summary Stats
    
    public var summaryStats: [SummaryStat] {
        [
            SummaryStat(
                title: "Total Revenue",
                value: formattedTotalRevenue,
                subtitle: "\(selectedPeriod.rawValue)",
                trend: revenueGrowth >= 0 ? .up : .down,
                trendValue: String(format: "%.0f%%", abs(revenueGrowth)),
                icon: "dollarsign.circle.fill",
                color: "primary"
            ),
            SummaryStat(
                title: "Performances",
                value: "\(insights.totalPerformances)",
                subtitle: "\(insights.periodPerformances) this \(selectedPeriod.rawValue.lowercased())",
                trend: insights.performanceGrowthPercent >= 0 ? .up : .down,
                trendValue: String(format: "%.0f%%", abs(insights.performanceGrowthPercent)),
                icon: "music.note.list",
                color: "secondary"
            ),
            SummaryStat(
                title: "Followers",
                value: formatNumber(insights.followerCount),
                subtitle: "Total audience",
                icon: "person.2.fill",
                color: "success"
            ),
            SummaryStat(
                title: "Avg Tip",
                value: formattedAverageTip,
                subtitle: "Per transaction",
                icon: "heart.fill",
                color: "warning"
            )
        ]
    }
    
    // MARK: - Best Time Insights
    
    public var bestDayInsight: String {
        guard let bestDay = insights.bestPerformingDays.first(where: { $0.isTopDay }) else {
            return "Not enough data yet"
        }
        return "\(bestDay.dayName)s are your best performing day"
    }
    
    public var bestHourInsight: String {
        guard let bestHour = insights.bestPerformingHours.first(where: { $0.isTopHour }) else {
            return "Not enough data yet"
        }
        return "Peak performance time is around \(bestHour.formattedHour)"
    }
    
    public var topLocationInsight: String {
        guard let topLocation = insights.topLocations.first else {
            return "Start performing to see your best spots"
        }
        return "\(topLocation.name) is your top earning location"
    }
    
    // MARK: - Smart Insights Computed Properties
    
    /// Get featured insights (high priority, max 3)
    public var featuredInsights: [SmartInsight] {
        smartInsights
            .filter { $0.priority >= .high }
            .prefix(3)
            .map { $0 }
    }
    
    /// Get all insights filtered by selected category
    public var filteredInsights: [SmartInsight] {
        guard let category = selectedInsightCategory else {
            return smartInsights
        }
        return smartInsights.filter { $0.category == category }
    }
    
    /// Get insight categories that have insights
    public var availableCategories: [InsightCategory] {
        let categories = Set(smartInsights.map { $0.category })
        return InsightCategory.allCases.filter { categories.contains($0) }
    }
    
    /// Check if there are any insights
    public var hasInsights: Bool {
        !smartInsights.isEmpty
    }
    
    /// Get count of high priority insights
    public var highPriorityCount: Int {
        smartInsights.filter { $0.priority >= .high }.count
    }
    
    // MARK: - Smart Insights Methods
    
    /// Select a category filter
    public func selectCategory(_ category: InsightCategory?) {
        selectedInsightCategory = category
    }
    
    /// Toggle category selection
    public func toggleCategory(_ category: InsightCategory) {
        if selectedInsightCategory == category {
            selectedInsightCategory = nil
        } else {
            selectedInsightCategory = category
        }
    }
    
    // MARK: - Dependencies
    
    private let insightsService = InsightsService.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    
    public init() {
        // Listen for period changes
        $selectedPeriod
            .dropFirst()
            .sink { [weak self] _ in
                Task {
                    await self?.loadInsights()
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Public Methods
    
    /// Load insights data from Firebase
    public func loadInsights() async {
        guard let userId = ServiceContainer.shared.currentUser?.id else {
            errorMessage = "Please log in to view insights"
            showError = true
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            insights = try await insightsService.fetchInsights(
                for: userId,
                period: selectedPeriod
            )
            
            // Generate smart insights from the data
            smartInsights = insightsService.generateSmartInsights(
                from: insights,
                period: selectedPeriod
            )
            
            print("[InsightsViewModel] Loaded insights: \(insights.totalPerformances) performances, $\(insights.totalRevenue) revenue, \(smartInsights.count) smart insights")
        } catch {
            errorMessage = "Failed to load insights: \(error.localizedDescription)"
            showError = true
            print("[InsightsViewModel] Error loading insights: \(error)")
        }
        
        isLoading = false
    }
    
    /// Refresh insights data (force refresh)
    public func refreshInsights() async {
        guard let userId = ServiceContainer.shared.currentUser?.id else { return }
        
        isRefreshing = true
        
        do {
            insights = try await insightsService.fetchInsights(
                for: userId,
                period: selectedPeriod,
                forceRefresh: true
            )
            
            // Generate smart insights from the data
            smartInsights = insightsService.generateSmartInsights(
                from: insights,
                period: selectedPeriod
            )
        } catch {
            errorMessage = "Failed to refresh insights"
            showError = true
        }
        
        isRefreshing = false
    }
    
    /// Alias for refreshable
    public func refreshStatsData() async {
        await refreshInsights()
    }
    
    /// Change the selected time period
    public func changePeriod(to period: InsightsPeriod) {
        selectedPeriod = period
    }
    
    // MARK: - Private Helpers
    
    private func formatCurrency(_ amount: Double) -> String {
        if amount >= 1000 {
            return String(format: "$%.1fK", amount / 1000)
        }
        return String(format: "$%.0f", amount)
    }
    
    private func formatNumber(_ number: Int) -> String {
        if number >= 1000 {
            return String(format: "%.1fK", Double(number) / 1000)
        }
        return "\(number)"
    }
}

// MARK: - Import for CLLocation
import CoreLocation
