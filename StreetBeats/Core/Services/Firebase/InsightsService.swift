//
//  InsightsService.swift
//  StreetBeats
//
//  Service for fetching and calculating performer insights from Firebase
//

import Foundation
import FirebaseFirestore
import CoreLocation
import Combine

/// Service responsible for fetching and calculating performer analytics
class InsightsService {
    
    // MARK: - Singleton
    static let shared = InsightsService()
    
    // MARK: - Dependencies
    private let firestoreService = FirestoreService.shared
    private let db = Firestore.firestore()
    
    // MARK: - Cache
    private var cachedInsights: [String: (insights: PerformerInsights, timestamp: Date)] = [:]
    private let cacheExpiration: TimeInterval = 300 // 5 minutes
    
    private init() {}
    
    // MARK: - Main Fetch Method
    
    /// Fetch complete insights for a performer
    /// - Parameters:
    ///   - performerId: The performer's user ID
    ///   - period: Time period to analyze
    ///   - forceRefresh: Bypass cache if true
    /// - Returns: PerformerInsights containing all analytics data
    func fetchInsights(
        for performerId: String,
        period: InsightsPeriod = .month,
        forceRefresh: Bool = false
    ) async throws -> PerformerInsights {
        
        let cacheKey = "\(performerId)_\(period.rawValue)"
        
        // Check cache
        if !forceRefresh,
           let cached = cachedInsights[cacheKey],
           Date().timeIntervalSince(cached.timestamp) < cacheExpiration {
            print("[InsightsService] Returning cached insights for \(performerId)")
            return cached.insights
        }
        
        print("[InsightsService] Fetching fresh insights for \(performerId), period: \(period.rawValue)")
        
        // Fetch all required data concurrently
        async let performancesTask = fetchAllPerformances(for: performerId)
        async let tipsTask = fetchAllTips(for: performerId)
        async let userTask = firestoreService.getUser(id: performerId)
        async let followerCountTask = firestoreService.getFollowerCount(performerId: performerId)
        
        let (performances, tips, user, followerCount) = try await (
            performancesTask,
            tipsTask,
            userTask,
            followerCountTask
        )
        
        // Calculate insights
        let insights = calculateInsights(
            performances: performances,
            tips: tips,
            user: user,
            followerCount: followerCount,
            period: period
        )
        
        // Cache results
        cachedInsights[cacheKey] = (insights, Date())
        
        return insights
    }
    
    // MARK: - Data Fetching
    
    /// Fetch all performances for a performer (no limit for accurate analytics)
    private func fetchAllPerformances(for performerId: String) async throws -> [Performance] {
        return try await firestoreService.getPerformances(forPerformerId: performerId, limit: 1000)
    }
    
    /// Fetch all tips received by a performer (with sender profile images)
    private func fetchAllTips(for performerId: String) async throws -> [Tip] {
        let tips = try await firestoreService.getTipsReceived(performerId: performerId, limit: 5000)
        // Enrich tips with sender profile images
        return await firestoreService.enrichTipsWithSenderProfileImages(tips)
    }
    
    // MARK: - Insights Calculation
    
    private func calculateInsights(
        performances: [Performance],
        tips: [Tip],
        user: User?,
        followerCount: Int,
        period: InsightsPeriod
    ) -> PerformerInsights {
        
        let periodStart = period.startDate
        let previousPeriodStart = period.previousPeriodStart
        
        // Filter data by period
        let periodPerformances = performances.filter { $0.startTime >= periodStart }
        let previousPeriodPerformances = performances.filter {
            $0.startTime >= previousPeriodStart && $0.startTime < periodStart
        }
        
        let periodTips = tips.filter { $0.timestamp >= periodStart }
        let previousPeriodTips = tips.filter {
            $0.timestamp >= previousPeriodStart && $0.timestamp < periodStart
        }
        
        // Revenue Calculations
        let totalRevenue = tips.reduce(0) { $0 + $1.amount }
        let periodRevenue = periodTips.reduce(0) { $0 + $1.amount }
        let previousPeriodRevenue = previousPeriodTips.reduce(0) { $0 + $1.amount }
        let revenueGrowth = calculateGrowthPercent(current: periodRevenue, previous: previousPeriodRevenue)
        let averageTip = tips.isEmpty ? 0 : totalRevenue / Double(tips.count)
        let largestTip = tips.map { $0.amount }.max() ?? 0
        
        // Performance Calculations
        let totalPerformances = performances.count
        let periodPerformanceCount = periodPerformances.count
        let previousPeriodPerformanceCount = previousPeriodPerformances.count
        let performanceGrowth = calculateGrowthPercent(
            current: Double(periodPerformanceCount),
            previous: Double(previousPeriodPerformanceCount)
        )
        
        // Duration calculations
        let totalHours = calculateTotalPerformanceHours(performances)
        let averageDuration = performances.isEmpty ? 0 : totalHours * 3600 / Double(performances.count)
        
        // Audience Calculations
        let totalViewers = performances.reduce(0) { $0 + $1.viewerCount }
        let averageViewers = performances.isEmpty ? 0 : totalViewers / performances.count
        
        // Tips Breakdown
        let uniqueTippers = Set(tips.map { $0.senderId }).count
        
        // Time Series Data
        let revenueByDay = calculateDailyRevenue(tips: periodTips, period: period)
        let performancesByDay = calculateDailyPerformances(performances: periodPerformances, period: period)
        
        // Location Insights
        let topLocations = calculateLocationInsights(performances: performances)
        
        // Top Tippers
        let topTippers = calculateTopTippers(tips: tips)
        
        // Genre Breakdown
        let genreBreakdown = calculateGenreBreakdown(performances: performances)
        
        // Best Times
        let bestDays = calculateBestDays(performances: performances)
        let bestHours = calculateBestHours(performances: performances)
        
        return PerformerInsights(
            totalRevenue: totalRevenue,
            periodRevenue: periodRevenue,
            previousPeriodRevenue: previousPeriodRevenue,
            revenueGrowthPercent: revenueGrowth,
            averageTipAmount: averageTip,
            largestTip: largestTip,
            totalPerformances: totalPerformances,
            periodPerformances: periodPerformanceCount,
            previousPeriodPerformances: previousPeriodPerformanceCount,
            performanceGrowthPercent: performanceGrowth,
            totalPerformanceHours: totalHours,
            averagePerformanceDuration: averageDuration,
            totalViewers: totalViewers,
            averageViewersPerShow: averageViewers,
            followerCount: followerCount,
            followerGrowthPercent: 0, // Would need historical data
            totalTipsCount: tips.count,
            periodTipsCount: periodTips.count,
            uniqueTippers: uniqueTippers,
            revenueByDay: revenueByDay,
            performancesByDay: performancesByDay,
            topLocations: topLocations,
            topTippers: topTippers,
            genreBreakdown: genreBreakdown,
            bestPerformingDays: bestDays,
            bestPerformingHours: bestHours,
            recentTips: Array(tips.prefix(10)),
            recentPerformances: Array(performances.prefix(5))
        )
    }

    
    // MARK: - Helper Calculations
    
    private func calculateGrowthPercent(current: Double, previous: Double) -> Double {
        guard previous > 0 else {
            return current > 0 ? 100 : 0
        }
        return ((current - previous) / previous) * 100
    }
    
    private func calculateTotalPerformanceHours(_ performances: [Performance]) -> Double {
        var totalSeconds: TimeInterval = 0
        
        for perf in performances {
            if let endTime = perf.endTime {
                totalSeconds += endTime.timeIntervalSince(perf.startTime)
            } else if perf.isLive {
                // Still live, count from start to now
                totalSeconds += Date().timeIntervalSince(perf.startTime)
            } else {
                // Ended but no endTime, estimate 2 hours
                totalSeconds += 7200
            }
        }
        
        return totalSeconds / 3600.0 // Convert to hours
    }
    
    private func calculateDailyRevenue(tips: [Tip], period: InsightsPeriod) -> [DailyRevenue] {
        let calendar = Calendar.current
        var dailyData: [Date: (amount: Double, count: Int)] = [:]
        
        // Initialize all days in period
        var currentDate = period.startDate
        while currentDate <= Date() {
            let dayStart = calendar.startOfDay(for: currentDate)
            dailyData[dayStart] = (0, 0)
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate) ?? Date()
        }
        
        // Aggregate tips by day
        for tip in tips {
            let dayStart = calendar.startOfDay(for: tip.timestamp)
            if var existing = dailyData[dayStart] {
                existing.amount += tip.amount
                existing.count += 1
                dailyData[dayStart] = existing
            }
        }
        
        // Convert to array sorted by date
        return dailyData.map { DailyRevenue(date: $0.key, amount: $0.value.amount, tipCount: $0.value.count) }
            .sorted { $0.date < $1.date }
    }
    
    private func calculateDailyPerformances(performances: [Performance], period: InsightsPeriod) -> [DailyPerformanceCount] {
        let calendar = Calendar.current
        var dailyData: [Date: (count: Int, duration: TimeInterval, revenue: Double)] = [:]
        
        // Initialize all days in period
        var currentDate = period.startDate
        while currentDate <= Date() {
            let dayStart = calendar.startOfDay(for: currentDate)
            dailyData[dayStart] = (0, 0, 0)
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate) ?? Date()
        }
        
        // Aggregate performances by day
        for perf in performances {
            let dayStart = calendar.startOfDay(for: perf.startTime)
            if var existing = dailyData[dayStart] {
                existing.count += 1
                if let endTime = perf.endTime {
                    existing.duration += endTime.timeIntervalSince(perf.startTime)
                }
                existing.revenue += perf.totalTips
                dailyData[dayStart] = existing
            }
        }
        
        return dailyData.map {
            DailyPerformanceCount(
                date: $0.key,
                count: $0.value.count,
                totalDuration: $0.value.duration,
                totalRevenue: $0.value.revenue
            )
        }.sorted { $0.date < $1.date }
    }
    
    private func calculateLocationInsights(performances: [Performance]) -> [LocationInsight] {
        var locationGroups: [String: (
            name: String,
            address: String,
            coordinate: CLLocationCoordinate2D,
            performances: [Performance]
        )] = [:]
        
        for perf in performances {
            let key = perf.address ?? "Unknown Location"
            
            if var existing = locationGroups[key] {
                existing.performances.append(perf)
                locationGroups[key] = existing
            } else {
                locationGroups[key] = (
                    name: extractLocationName(from: perf.address),
                    address: perf.address ?? "Unknown",
                    coordinate: perf.location.coordinate,
                    performances: [perf]
                )
            }
        }
        
        return locationGroups.map { (key, data) in
            let totalRevenue = data.performances.reduce(0) { $0 + $1.totalTips }
            let totalViewers = data.performances.reduce(0) { $0 + $1.viewerCount }
            let lastPerf = data.performances.max { $0.startTime < $1.startTime }
            
            return LocationInsight(
                id: key,
                name: data.name,
                address: data.address,
                coordinate: data.coordinate,
                performanceCount: data.performances.count,
                totalRevenue: totalRevenue,
                averageRevenue: data.performances.isEmpty ? 0 : totalRevenue / Double(data.performances.count),
                totalViewers: totalViewers,
                averageViewers: data.performances.isEmpty ? 0 : totalViewers / data.performances.count,
                lastPerformance: lastPerf?.startTime
            )
        }
        .sorted { $0.totalRevenue > $1.totalRevenue }
        .prefix(10)
        .map { $0 }
    }
    
    private func extractLocationName(from address: String?) -> String {
        guard let address = address else { return "Unknown" }
        
        // Extract first line or venue name
        let components = address.components(separatedBy: ",")
        if let first = components.first?.trimmingCharacters(in: .whitespaces) {
            return first
        }
        return address
    }
    
    private func calculateTopTippers(tips: [Tip]) -> [TipperInsight] {
        var tipperData: [String: (name: String, profileImage: String?, total: Double, count: Int, lastDate: Date)] = [:]
        
        for tip in tips {
            if var existing = tipperData[tip.senderId] {
                existing.total += tip.amount
                existing.count += 1
                if tip.timestamp > existing.lastDate {
                    existing.lastDate = tip.timestamp
                }
                // Update profile image if we have one and existing doesn't
                if existing.profileImage == nil, let image = tip.senderProfileImageBase64 {
                    existing.profileImage = image
                }
                tipperData[tip.senderId] = existing
            } else {
                tipperData[tip.senderId] = (tip.senderName, tip.senderProfileImageBase64, tip.amount, 1, tip.timestamp)
            }
        }
        
        let sorted = tipperData.sorted { $0.value.total > $1.value.total }
        let topTipperIds = Set(sorted.prefix(3).map { $0.key })
        
        return sorted.prefix(10).map { (userId, data) in
            TipperInsight(
                userId: userId,
                displayName: data.name,
                profileImageBase64: data.profileImage,
                totalTipped: data.total,
                tipCount: data.count,
                averageTip: data.total / Double(data.count),
                lastTipDate: data.lastDate,
                isTopSupporter: topTipperIds.contains(userId)
            )
        }
    }
    
    private func calculateGenreBreakdown(performances: [Performance]) -> [GenreInsight] {
        var genreData: [MusicGenre: (count: Int, revenue: Double)] = [:]
        
        for perf in performances {
            let genre = perf.genre ?? .other
            if var existing = genreData[genre] {
                existing.count += 1
                existing.revenue += perf.totalTips
                genreData[genre] = existing
            } else {
                genreData[genre] = (1, perf.totalTips)
            }
        }
        
        let totalPerformances = performances.count
        
        return genreData.map { (genre, data) in
            GenreInsight(
                genre: genre,
                performanceCount: data.count,
                totalRevenue: data.revenue,
                averageRevenue: data.count > 0 ? data.revenue / Double(data.count) : 0,
                percentage: totalPerformances > 0 ? Double(data.count) / Double(totalPerformances) * 100 : 0
            )
        }.sorted { $0.totalRevenue > $1.totalRevenue }
    }
    
    private func calculateBestDays(performances: [Performance]) -> [DayOfWeekInsight] {
        let calendar = Calendar.current
        var dayData: [Int: (count: Int, revenue: Double, viewers: Int)] = [:]
        
        // Initialize all days
        for day in 1...7 {
            dayData[day] = (0, 0, 0)
        }
        
        for perf in performances {
            let weekday = calendar.component(.weekday, from: perf.startTime)
            if var existing = dayData[weekday] {
                existing.count += 1
                existing.revenue += perf.totalTips
                existing.viewers += perf.viewerCount
                dayData[weekday] = existing
            }
        }
        
        let topDay = dayData.max { $0.value.revenue < $1.value.revenue }?.key
        
        return dayData.map { (day, data) in
            DayOfWeekInsight(
                dayOfWeek: day,
                performanceCount: data.count,
                averageRevenue: data.count > 0 ? data.revenue / Double(data.count) : 0,
                averageViewers: data.count > 0 ? data.viewers / data.count : 0,
                isTopDay: day == topDay
            )
        }.sorted { $0.dayOfWeek < $1.dayOfWeek }
    }
    
    private func calculateBestHours(performances: [Performance]) -> [HourInsight] {
        let calendar = Calendar.current
        var hourData: [Int: (count: Int, revenue: Double, viewers: Int)] = [:]
        
        // Initialize common performance hours (8am - 11pm)
        for hour in 8...23 {
            hourData[hour] = (0, 0, 0)
        }
        
        for perf in performances {
            let hour = calendar.component(.hour, from: perf.startTime)
            if var existing = hourData[hour] {
                existing.count += 1
                existing.revenue += perf.totalTips
                existing.viewers += perf.viewerCount
                hourData[hour] = existing
            } else {
                hourData[hour] = (1, perf.totalTips, perf.viewerCount)
            }
        }
        
        let topHour = hourData.max { $0.value.revenue < $1.value.revenue }?.key
        
        return hourData.map { (hour, data) in
            HourInsight(
                hour: hour,
                performanceCount: data.count,
                averageRevenue: data.count > 0 ? data.revenue / Double(data.count) : 0,
                averageViewers: data.count > 0 ? data.viewers / data.count : 0,
                isTopHour: hour == topHour
            )
        }.sorted { $0.hour < $1.hour }
    }
    
    // MARK: - Cache Management
    
    func clearCache() {
        cachedInsights.removeAll()
    }
    
    func clearCache(for performerId: String) {
        cachedInsights = cachedInsights.filter { !$0.key.hasPrefix(performerId) }
    }

    
    // ============================================
    // MARK: - SMART INSIGHTS GENERATION
    // ============================================
    
    /// Generate actionable smart insights from performer data
    /// - Parameters:
    ///   - insights: The performer's analytics data
    ///   - period: The selected time period
    /// - Returns: Array of smart insights sorted by priority
    func generateSmartInsights(
        from insights: PerformerInsights,
        period: InsightsPeriod
    ) -> [SmartInsight] {
        var generatedInsights: [SmartInsight] = []
        
        // Revenue Insights
        generatedInsights.append(contentsOf: generateRevenueInsights(from: insights, period: period))
        
        // Performance Insights
        generatedInsights.append(contentsOf: generatePerformanceInsights(from: insights, period: period))
        
        // Timing Insights
        generatedInsights.append(contentsOf: generateTimingInsights(from: insights))
        
        // Location Insights
        generatedInsights.append(contentsOf: generateLocationInsights(from: insights))
        
        // Audience Insights
        generatedInsights.append(contentsOf: generateAudienceInsights(from: insights, period: period))
        
        // Milestone Insights
        generatedInsights.append(contentsOf: generateMilestoneInsights(from: insights))
        
        // Sort by priority (highest first)
        return generatedInsights.sorted {
            if $0.priority != $1.priority {
                return $0.priority > $1.priority
            }
            return $0.createdAt > $1.createdAt
        }
    }
    
    // MARK: - Revenue Insights
    
    private func generateRevenueInsights(
        from insights: PerformerInsights,
        period: InsightsPeriod
    ) -> [SmartInsight] {
        var results: [SmartInsight] = []
        let growth = insights.revenueGrowthPercent
        
        // Strong growth celebration
        if growth >= 20 {
            results.append(SmartInsight(
                type: .celebration,
                category: .revenue,
                priority: .high,
                title: "Revenue is Soaring! 🚀",
                message: "Your earnings are up \(String(format: "%.0f%%", growth)) compared to last \(period.rawValue.lowercased()). Keep up the amazing work!",
                recommendation: "Consider extending your performance hours to capitalize on this momentum.",
                metric: InsightMetric(
                    value: formatCurrency(insights.periodRevenue),
                    label: "This \(period.rawValue)",
                    changePercent: growth,
                    previousValue: formatCurrency(insights.previousPeriodRevenue)
                ),
                trend: .up
            ))
        }
        // Moderate growth
        else if growth >= 5 {
            results.append(SmartInsight(
                type: .opportunity,
                category: .revenue,
                priority: .medium,
                title: "Steady Growth",
                message: "Revenue is up \(String(format: "%.0f%%", growth)) this \(period.rawValue.lowercased()). You're on the right track!",
                recommendation: "Try performing at your top location more often to boost earnings further.",
                trend: .up
            ))
        }
        // Declining revenue warning
        else if growth < -10 {
            results.append(SmartInsight(
                type: .warning,
                category: .revenue,
                priority: .high,
                title: "Revenue Dip Detected",
                message: "Your earnings are down \(String(format: "%.0f%%", abs(growth))) compared to last \(period.rawValue.lowercased()).",
                recommendation: "Try experimenting with new locations or adjusting your performance times to reach more listeners.",
                metric: InsightMetric(
                    value: formatCurrency(insights.periodRevenue),
                    label: "This \(period.rawValue)",
                    changePercent: growth,
                    previousValue: formatCurrency(insights.previousPeriodRevenue)
                ),
                trend: .down
            ))
        }
        
        // Average tip insight
        if insights.averageTipAmount > 0 {
            let avgTip = insights.averageTipAmount
            if avgTip >= 10 {
                results.append(SmartInsight(
                    type: .tip,
                    category: .revenue,
                    priority: .low,
                    title: "Generous Supporters",
                    message: "Your average tip is \(formatCurrency(avgTip)). Your audience really appreciates your music!",
                    recommendation: "Engage with your top supporters - a simple thank you can encourage repeat tips."
                ))
            }
        }
        
        // Largest tip celebration
        if insights.largestTip >= 50 {
            results.append(SmartInsight(
                type: .milestone,
                category: .revenue,
                priority: .medium,
                title: "Big Tip Received!",
                message: "Someone tipped you \(formatCurrency(insights.largestTip))! That's your largest tip yet.",
                recommendation: "Consider sending a thank you message to your top supporters."
            ))
        }
        
        return results
    }

    
    // MARK: - Performance Insights
    
    private func generatePerformanceInsights(
        from insights: PerformerInsights,
        period: InsightsPeriod
    ) -> [SmartInsight] {
        var results: [SmartInsight] = []
        let growth = insights.performanceGrowthPercent
        
        // Performance frequency insights
        if insights.periodPerformances == 0 && insights.totalPerformances > 0 {
            results.append(SmartInsight(
                type: .warning,
                category: .engagement,
                priority: .critical,
                title: "Time to Go Live!",
                message: "You haven't performed this \(period.rawValue.lowercased()) yet. Your fans miss you!",
                recommendation: "Schedule your next performance to keep your momentum going.",
                actionLabel: "Go Live Now"
            ))
        } else if growth >= 25 {
            results.append(SmartInsight(
                type: .celebration,
                category: .engagement,
                priority: .medium,
                title: "Performing More Than Ever",
                message: "You've done \(insights.periodPerformances) shows this \(period.rawValue.lowercased()) - that's \(String(format: "%.0f%%", growth)) more than before!",
                recommendation: "Your consistency is paying off. Keep this schedule going!"
            ))
        }
        
        // Duration insights
        let avgDurationMinutes = Int(insights.averagePerformanceDuration / 60)
        if avgDurationMinutes > 0 {
            if avgDurationMinutes >= 90 {
                results.append(SmartInsight(
                    type: .tip,
                    category: .engagement,
                    priority: .low,
                    title: "Marathon Performer",
                    message: "Your average show is \(avgDurationMinutes) minutes. That's impressive dedication!",
                    recommendation: "Consider adding short breaks to keep energy high throughout longer sets."
                ))
            } else if avgDurationMinutes < 30 && insights.totalPerformances >= 3 {
                results.append(SmartInsight(
                    type: .opportunity,
                    category: .engagement,
                    priority: .medium,
                    title: "Extend Your Sets",
                    message: "Your average show is \(avgDurationMinutes) minutes. Longer performances often earn more tips.",
                    recommendation: "Try extending your set by 15-20 minutes and see if your earnings improve."
                ))
            }
        }
        
        return results
    }
    
    // MARK: - Timing Insights
    
    private func generateTimingInsights(from insights: PerformerInsights) -> [SmartInsight] {
        var results: [SmartInsight] = []
        
        // Best day insight
        if let bestDay = insights.bestPerformingDays.first(where: { $0.isTopDay }) {
            let avgRevenue = bestDay.averageRevenue
            if avgRevenue > 0 {
                results.append(SmartInsight(
                    type: .pattern,
                    category: .timing,
                    priority: .high,
                    title: "\(bestDay.dayName) is Your Day",
                    message: "You earn an average of \(formatCurrency(avgRevenue)) on \(bestDay.dayName)s - your best performing day!",
                    recommendation: "Prioritize \(bestDay.dayName) performances in your schedule for maximum earnings.",
                    metric: InsightMetric(
                        value: formatCurrency(avgRevenue),
                        label: "Avg on \(bestDay.dayName)s"
                    )
                ))
            }
        }
        
        // Best hour insight
        if let bestHour = insights.bestPerformingHours.first(where: { $0.isTopHour }) {
            results.append(SmartInsight(
                type: .pattern,
                category: .timing,
                priority: .medium,
                title: "Peak Hour: \(bestHour.formattedHour)",
                message: "Starting performances around \(bestHour.formattedHour) tends to bring in more tips.",
                recommendation: "Schedule your next show to start around \(bestHour.formattedHour) for optimal earnings."
            ))
        }
        
        // Weekend vs weekday comparison
        let weekendDays = insights.bestPerformingDays.filter { [1, 7].contains($0.dayOfWeek) }
        let weekdayDays = insights.bestPerformingDays.filter { ![1, 7].contains($0.dayOfWeek) }
        
        let weekendAvg = weekendDays.isEmpty ? 0 : weekendDays.reduce(0) { $0 + $1.averageRevenue } / Double(weekendDays.count)
        let weekdayAvg = weekdayDays.isEmpty ? 0 : weekdayDays.reduce(0) { $0 + $1.averageRevenue } / Double(weekdayDays.count)
        
        if weekendAvg > 0 && weekdayAvg > 0 {
            let diff = ((weekendAvg - weekdayAvg) / weekdayAvg) * 100
            if abs(diff) >= 20 {
                if diff > 0 {
                    results.append(SmartInsight(
                        type: .tip,
                        category: .timing,
                        priority: .medium,
                        title: "Weekends Pay More",
                        message: "You earn \(String(format: "%.0f%%", diff)) more on weekends than weekdays.",
                        recommendation: "Focus on Saturday and Sunday performances for better returns."
                    ))
                } else {
                    results.append(SmartInsight(
                        type: .tip,
                        category: .timing,
                        priority: .medium,
                        title: "Weekday Warrior",
                        message: "Surprisingly, you earn \(String(format: "%.0f%%", abs(diff))) more on weekdays!",
                        recommendation: "Your weekday audience may be more engaged. Keep targeting those slots."
                    ))
                }
            }
        }
        
        return results
    }

    
    // MARK: - Location Insights
    
    private func generateLocationInsights(from insights: PerformerInsights) -> [SmartInsight] {
        var results: [SmartInsight] = []
        
        guard !insights.topLocations.isEmpty else {
            results.append(SmartInsight(
                type: .tip,
                category: .location,
                priority: .medium,
                title: "Explore New Spots",
                message: "Start performing to discover which locations work best for you!",
                recommendation: "Try different spots to find your ideal performance location.",
                actionLabel: "Go Live"
            ))
            return results
        }
        
        // Top location insight
        if let topLocation = insights.topLocations.first {
            results.append(SmartInsight(
                type: .pattern,
                category: .location,
                priority: .high,
                title: "Your Best Spot",
                message: "\(topLocation.name) is your top earning location with \(formatCurrency(topLocation.totalRevenue)) total revenue.",
                recommendation: "This location clearly works well for you. Consider making it your regular spot.",
                metric: InsightMetric(
                    value: formatCurrency(topLocation.totalRevenue),
                    label: "\(topLocation.performanceCount) shows"
                )
            ))
        }
        
        // Location diversity insight
        let locationCount = insights.topLocations.count
        if locationCount >= 5 {
            results.append(SmartInsight(
                type: .tip,
                category: .location,
                priority: .low,
                title: "Location Explorer",
                message: "You've performed at \(locationCount) different locations. Great for reaching new audiences!",
                recommendation: "Compare earnings across locations to find your optimal spots."
            ))
        } else if locationCount == 1 && insights.totalPerformances >= 5 {
            results.append(SmartInsight(
                type: .opportunity,
                category: .location,
                priority: .medium,
                title: "Try New Locations",
                message: "You've only performed at one location. Expanding could help you grow your audience.",
                recommendation: "Try a new spot this week - you might find an even better location!"
            ))
        }
        
        // Compare top locations
        if insights.topLocations.count >= 2 {
            let first = insights.topLocations[0]
            let second = insights.topLocations[1]
            let avgFirst = first.performanceCount > 0 ? first.totalRevenue / Double(first.performanceCount) : 0
            let avgSecond = second.performanceCount > 0 ? second.totalRevenue / Double(second.performanceCount) : 0
            
            if avgFirst > 0 && avgSecond > 0 {
                let diff = ((avgFirst - avgSecond) / avgSecond) * 100
                if diff >= 30 {
                    results.append(SmartInsight(
                        type: .comparison,
                        category: .location,
                        priority: .medium,
                        title: "Location Comparison",
                        message: "\(first.name) earns you \(String(format: "%.0f%%", diff)) more per show than \(second.name).",
                        recommendation: "Consider performing more at \(first.name) to maximize your earnings."
                    ))
                }
            }
        }
        
        return results
    }
    
    // MARK: - Audience Insights
    
    private func generateAudienceInsights(
        from insights: PerformerInsights,
        period: InsightsPeriod
    ) -> [SmartInsight] {
        var results: [SmartInsight] = []
        
        // Follower insights
        let followers = insights.followerCount
        if followers >= 100 {
            results.append(SmartInsight(
                type: .milestone,
                category: .audience,
                priority: .high,
                title: "100+ Followers! 🎉",
                message: "You've built a community of \(followers) followers. That's a real achievement!",
                recommendation: "Engage with your community - they're your biggest supporters."
            ))
        } else if followers >= 50 {
            results.append(SmartInsight(
                type: .celebration,
                category: .audience,
                priority: .medium,
                title: "Growing Fanbase",
                message: "You have \(followers) followers and growing!",
                recommendation: "Keep performing consistently to attract more followers."
            ))
        } else if followers < 10 && insights.totalPerformances >= 5 {
            results.append(SmartInsight(
                type: .opportunity,
                category: .audience,
                priority: .medium,
                title: "Build Your Following",
                message: "You have \(followers) followers. Let's grow that number!",
                recommendation: "Encourage viewers to follow you during performances for updates on your next show."
            ))
        }
        
        // Viewer engagement
        let avgViewers = insights.averageViewersPerShow
        if avgViewers >= 20 {
            results.append(SmartInsight(
                type: .celebration,
                category: .audience,
                priority: .medium,
                title: "Crowd Puller",
                message: "You average \(avgViewers) viewers per show. People love watching you perform!",
                recommendation: "With this audience size, consider promoting your tip jar more during shows."
            ))
        }
        
        // Unique supporters insight
        let uniqueTippers = insights.uniqueTippers
        if uniqueTippers >= 10 {
            results.append(SmartInsight(
                type: .celebration,
                category: .audience,
                priority: .medium,
                title: "Diverse Support",
                message: "\(uniqueTippers) different people have tipped you. You're reaching a wide audience!",
                recommendation: "A diverse supporter base means sustainable income. Keep it up!"
            ))
        }
        
        return results
    }

    
    // MARK: - Milestone Insights
    
    private func generateMilestoneInsights(from insights: PerformerInsights) -> [SmartInsight] {
        var results: [SmartInsight] = []
        
        // Revenue milestones
        let totalRevenue = insights.totalRevenue
        let milestones = [100, 500, 1000, 5000, 10000]
        
        for milestone in milestones {
            if totalRevenue >= Double(milestone) && totalRevenue < Double(milestone) * 1.5 {
                results.append(SmartInsight(
                    type: .milestone,
                    category: .revenue,
                    priority: .high,
                    title: "$\(milestone) Earned! 🏆",
                    message: "You've earned over $\(milestone) in total tips. Incredible achievement!",
                    recommendation: milestone < 10000 ? "Next goal: $\(milestone * 2). You're \(String(format: "%.0f%%", (totalRevenue / Double(milestone * 2)) * 100)) of the way there!" : "You're a top earner on StreetBeats!"
                ))
                break
            }
        }
        
        // Performance count milestones
        let totalShows = insights.totalPerformances
        let showMilestones = [10, 25, 50, 100, 250]
        
        for milestone in showMilestones {
            if totalShows >= milestone && totalShows < Int(Double(milestone) * 1.3) {
                results.append(SmartInsight(
                    type: .milestone,
                    category: .engagement,
                    priority: .medium,
                    title: "\(milestone) Shows Complete! 🎤",
                    message: "You've done \(totalShows) performances. Your dedication is inspiring!",
                    recommendation: "Experience makes perfect. Each show helps you grow as a performer."
                ))
                break
            }
        }
        
        // First performance celebration
        if totalShows == 1 {
            results.append(SmartInsight(
                type: .celebration,
                category: .growth,
                priority: .high,
                title: "First Show Done! 🎉",
                message: "Congratulations on your first performance! This is just the beginning.",
                recommendation: "Keep performing regularly to build your audience and reputation."
            ))
        }
        
        // Tip count milestones
        let totalTips = insights.totalTipsCount
        let tipMilestones = [10, 50, 100, 500]
        
        for milestone in tipMilestones {
            if totalTips >= milestone && totalTips < Int(Double(milestone) * 1.3) {
                results.append(SmartInsight(
                    type: .milestone,
                    category: .revenue,
                    priority: .medium,
                    title: "\(milestone) Tips Received!",
                    message: "You've received \(totalTips) tips from your supporters. People love what you do!",
                    recommendation: "Each tip is a vote of confidence in your music. Keep creating!"
                ))
                break
            }
        }
        
        // Hours performed milestone
        let totalHours = Int(insights.totalPerformanceHours)
        let hourMilestones = [10, 25, 50, 100]
        
        for milestone in hourMilestones {
            if totalHours >= milestone && totalHours < Int(Double(milestone) * 1.3) {
                results.append(SmartInsight(
                    type: .milestone,
                    category: .engagement,
                    priority: .low,
                    title: "\(milestone)+ Hours Performed",
                    message: "You've performed for over \(totalHours) hours total. That's serious dedication!",
                    recommendation: "Your stage time is building valuable experience."
                ))
                break
            }
        }
        
        return results
    }
    
    // MARK: - Formatting Helper
    
    private func formatCurrency(_ amount: Double) -> String {
        if amount >= 1000 {
            return String(format: "$%.1fK", amount / 1000)
        }
        return String(format: "$%.0f", amount)
    }
}