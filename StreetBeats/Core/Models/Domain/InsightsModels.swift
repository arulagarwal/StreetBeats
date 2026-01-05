//
//  InsightsModels.swift
//  StreetBeats
//
//  Domain Models for Performer Insights & Analytics
//

import Foundation
import CoreLocation

// MARK: - Time Period

/// Time period for filtering analytics data
public enum InsightsPeriod: String, CaseIterable, Identifiable {
    case week = "Week"
    case month = "Month"
    case quarter = "Quarter"
    case year = "Year"
    case allTime = "All Time"
    
    public var id: String { rawValue }
    
    public var days: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        case .year: return 365
        case .allTime: return 3650 // ~10 years
        }
    }
    
    public var startDate: Date {
        Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
    }
    
    public var previousPeriodStart: Date {
        Calendar.current.date(byAdding: .day, value: -(days * 2), to: Date()) ?? Date()
    }
}

// MARK: - Performer Insights

/// Main container for all performer insights data
public struct PerformerInsights: Equatable {
    // Revenue Metrics
    public let totalRevenue: Double
    public let periodRevenue: Double
    public let previousPeriodRevenue: Double
    public let revenueGrowthPercent: Double
    public let averageTipAmount: Double
    public let largestTip: Double
    
    // Performance Metrics
    public let totalPerformances: Int
    public let periodPerformances: Int
    public let previousPeriodPerformances: Int
    public let performanceGrowthPercent: Double
    public let totalPerformanceHours: Double
    public let averagePerformanceDuration: TimeInterval
    
    // Audience Metrics
    public let totalViewers: Int
    public let averageViewersPerShow: Int
    public let followerCount: Int
    public let followerGrowthPercent: Double
    
    // Tips Breakdown
    public let totalTipsCount: Int
    public let periodTipsCount: Int
    public let uniqueTippers: Int
    
    // Time Series Data
    public let revenueByDay: [DailyRevenue]
    public let performancesByDay: [DailyPerformanceCount]
    
    // Top Locations
    public let topLocations: [LocationInsight]
    
    // Top Tippers
    public let topTippers: [TipperInsight]
    
    // Genre Performance
    public let genreBreakdown: [GenreInsight]
    
    // Time-based Insights
    public let bestPerformingDays: [DayOfWeekInsight]
    public let bestPerformingHours: [HourInsight]
    
    // Recent Activity
    public let recentTips: [Tip]
    public let recentPerformances: [Performance]
    
    public init(
        totalRevenue: Double = 0,
        periodRevenue: Double = 0,
        previousPeriodRevenue: Double = 0,
        revenueGrowthPercent: Double = 0,
        averageTipAmount: Double = 0,
        largestTip: Double = 0,
        totalPerformances: Int = 0,
        periodPerformances: Int = 0,
        previousPeriodPerformances: Int = 0,
        performanceGrowthPercent: Double = 0,
        totalPerformanceHours: Double = 0,
        averagePerformanceDuration: TimeInterval = 0,
        totalViewers: Int = 0,
        averageViewersPerShow: Int = 0,
        followerCount: Int = 0,
        followerGrowthPercent: Double = 0,
        totalTipsCount: Int = 0,
        periodTipsCount: Int = 0,
        uniqueTippers: Int = 0,
        revenueByDay: [DailyRevenue] = [],
        performancesByDay: [DailyPerformanceCount] = [],
        topLocations: [LocationInsight] = [],
        topTippers: [TipperInsight] = [],
        genreBreakdown: [GenreInsight] = [],
        bestPerformingDays: [DayOfWeekInsight] = [],
        bestPerformingHours: [HourInsight] = [],
        recentTips: [Tip] = [],
        recentPerformances: [Performance] = []
    ) {
        self.totalRevenue = totalRevenue
        self.periodRevenue = periodRevenue
        self.previousPeriodRevenue = previousPeriodRevenue
        self.revenueGrowthPercent = revenueGrowthPercent
        self.averageTipAmount = averageTipAmount
        self.largestTip = largestTip
        self.totalPerformances = totalPerformances
        self.periodPerformances = periodPerformances
        self.previousPeriodPerformances = previousPeriodPerformances
        self.performanceGrowthPercent = performanceGrowthPercent
        self.totalPerformanceHours = totalPerformanceHours
        self.averagePerformanceDuration = averagePerformanceDuration
        self.totalViewers = totalViewers
        self.averageViewersPerShow = averageViewersPerShow
        self.followerCount = followerCount
        self.followerGrowthPercent = followerGrowthPercent
        self.totalTipsCount = totalTipsCount
        self.periodTipsCount = periodTipsCount
        self.uniqueTippers = uniqueTippers
        self.revenueByDay = revenueByDay
        self.performancesByDay = performancesByDay
        self.topLocations = topLocations
        self.topTippers = topTippers
        self.genreBreakdown = genreBreakdown
        self.bestPerformingDays = bestPerformingDays
        self.bestPerformingHours = bestPerformingHours
        self.recentTips = recentTips
        self.recentPerformances = recentPerformances
    }
    
    public static let empty = PerformerInsights()
}

// MARK: - Daily Revenue

public struct DailyRevenue: Identifiable, Equatable {
    public let id: String
    public let date: Date
    public let amount: Double
    public let tipCount: Int
    
    public init(date: Date, amount: Double, tipCount: Int) {
        self.id = date.ISO8601Format()
        self.date = date
        self.amount = amount
        self.tipCount = tipCount
    }
    
    public var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }
    
    public var dayOfWeek: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }
}

// MARK: - Daily Performance Count

public struct DailyPerformanceCount: Identifiable, Equatable {
    public let id: String
    public let date: Date
    public let count: Int
    public let totalDuration: TimeInterval
    public let totalRevenue: Double
    
    public init(date: Date, count: Int, totalDuration: TimeInterval, totalRevenue: Double) {
        self.id = date.ISO8601Format()
        self.date = date
        self.count = count
        self.totalDuration = totalDuration
        self.totalRevenue = totalRevenue
    }
}

// MARK: - Location Insight

public struct LocationInsight: Identifiable, Equatable {
    public let id: String
    public let name: String
    public let address: String
    public let coordinate: CLLocationCoordinate2D
    public let performanceCount: Int
    public let totalRevenue: Double
    public let averageRevenue: Double
    public let totalViewers: Int
    public let averageViewers: Int
    public let lastPerformance: Date?
    
    public init(
        id: String = UUID().uuidString,
        name: String,
        address: String,
        coordinate: CLLocationCoordinate2D,
        performanceCount: Int,
        totalRevenue: Double,
        averageRevenue: Double,
        totalViewers: Int,
        averageViewers: Int,
        lastPerformance: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.coordinate = coordinate
        self.performanceCount = performanceCount
        self.totalRevenue = totalRevenue
        self.averageRevenue = averageRevenue
        self.totalViewers = totalViewers
        self.averageViewers = averageViewers
        self.lastPerformance = lastPerformance
    }
    
    public static func == (lhs: LocationInsight, rhs: LocationInsight) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Tipper Insight

public struct TipperInsight: Identifiable, Equatable {
    public let id: String
    public let userId: String
    public let displayName: String
    public let profileImageBase64: String?  // Listener's profile image
    public let totalTipped: Double
    public let tipCount: Int
    public let averageTip: Double
    public let lastTipDate: Date
    public let isTopSupporter: Bool
    
    public init(
        id: String = UUID().uuidString,
        userId: String,
        displayName: String,
        profileImageBase64: String? = nil,
        totalTipped: Double,
        tipCount: Int,
        averageTip: Double,
        lastTipDate: Date,
        isTopSupporter: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.displayName = displayName
        self.profileImageBase64 = profileImageBase64
        self.totalTipped = totalTipped
        self.tipCount = tipCount
        self.averageTip = averageTip
        self.lastTipDate = lastTipDate
        self.isTopSupporter = isTopSupporter
    }
}

// MARK: - Genre Insight

public struct GenreInsight: Identifiable, Equatable {
    public let id: String
    public let genre: MusicGenre
    public let performanceCount: Int
    public let totalRevenue: Double
    public let averageRevenue: Double
    public let percentage: Double
    
    public init(
        genre: MusicGenre,
        performanceCount: Int,
        totalRevenue: Double,
        averageRevenue: Double,
        percentage: Double
    ) {
        self.id = genre.rawValue
        self.genre = genre
        self.performanceCount = performanceCount
        self.totalRevenue = totalRevenue
        self.averageRevenue = averageRevenue
        self.percentage = percentage
    }
}

// MARK: - Day of Week Insight

public struct DayOfWeekInsight: Identifiable, Equatable {
    public let id: Int
    public let dayOfWeek: Int // 1 = Sunday, 7 = Saturday
    public let dayName: String
    public let performanceCount: Int
    public let averageRevenue: Double
    public let averageViewers: Int
    public let isTopDay: Bool
    
    public init(
        dayOfWeek: Int,
        performanceCount: Int,
        averageRevenue: Double,
        averageViewers: Int,
        isTopDay: Bool = false
    ) {
        self.id = dayOfWeek
        self.dayOfWeek = dayOfWeek
        self.performanceCount = performanceCount
        self.averageRevenue = averageRevenue
        self.averageViewers = averageViewers
        self.isTopDay = isTopDay
        
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        let calendar = Calendar.current
        let date = calendar.date(from: DateComponents(weekday: dayOfWeek)) ?? Date()
        self.dayName = formatter.string(from: date)
    }
}

// MARK: - Hour Insight

public struct HourInsight: Identifiable, Equatable {
    public let id: Int
    public let hour: Int // 0-23
    public let performanceCount: Int
    public let averageRevenue: Double
    public let averageViewers: Int
    public let isTopHour: Bool
    
    public init(
        hour: Int,
        performanceCount: Int,
        averageRevenue: Double,
        averageViewers: Int,
        isTopHour: Bool = false
    ) {
        self.id = hour
        self.hour = hour
        self.performanceCount = performanceCount
        self.averageRevenue = averageRevenue
        self.averageViewers = averageViewers
        self.isTopHour = isTopHour
    }
    
    public var formattedHour: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "ha"
        let date = Calendar.current.date(from: DateComponents(hour: hour)) ?? Date()
        return formatter.string(from: date).lowercased()
    }
}

// MARK: - Insight Card Type

public enum InsightCardType: String, CaseIterable {
    case revenue = "Revenue"
    case performances = "Performances"
    case audience = "Audience"
    case tips = "Tips"
    case locations = "Locations"
    case timing = "Best Times"
}

// MARK: - Summary Stat

public struct SummaryStat: Identifiable {
    public let id = UUID()
    public let title: String
    public let value: String
    public let subtitle: String?
    public let trend: TrendDirection?
    public let trendValue: String?
    public let icon: String
    public let color: String
    
    public init(
        title: String,
        value: String,
        subtitle: String? = nil,
        trend: TrendDirection? = nil,
        trendValue: String? = nil,
        icon: String,
        color: String = "primary"
    ) {
        self.title = title
        self.value = value
        self.subtitle = subtitle
        self.trend = trend
        self.trendValue = trendValue
        self.icon = icon
        self.color = color
    }
}

// MARK: - Trend Direction

public enum TrendDirection {
    case up
    case down
    case neutral
    
    public var icon: String {
        switch self {
        case .up: return "arrow.up.right"
        case .down: return "arrow.down.right"
        case .neutral: return "minus"
        }
    }
    
    public var isPositive: Bool {
        self == .up
    }
}


// MARK: - Smart Insight

/// A data-driven insight with actionable recommendations
public struct SmartInsight: Identifiable, Equatable {
    public let id: String
    public let type: InsightType
    public let category: InsightCategory
    public let priority: InsightPriority
    public let title: String
    public let message: String
    public let recommendation: String?
    public let metric: InsightMetric?
    public let trend: TrendDirection?
    public let actionLabel: String?
    public let createdAt: Date
    
    public init(
        id: String = UUID().uuidString,
        type: InsightType,
        category: InsightCategory,
        priority: InsightPriority = .medium,
        title: String,
        message: String,
        recommendation: String? = nil,
        metric: InsightMetric? = nil,
        trend: TrendDirection? = nil,
        actionLabel: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.type = type
        self.category = category
        self.priority = priority
        self.title = title
        self.message = message
        self.recommendation = recommendation
        self.metric = metric
        self.trend = trend
        self.actionLabel = actionLabel
        self.createdAt = createdAt
    }
}

// MARK: - Insight Type

public enum InsightType: String, CaseIterable {
    case milestone = "milestone"
    case opportunity = "opportunity"
    case warning = "warning"
    case tip = "tip"
    case celebration = "celebration"
    case pattern = "pattern"
    case comparison = "comparison"
    
    public var icon: String {
        switch self {
        case .milestone: return "trophy.fill"
        case .opportunity: return "arrow.up.right.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .tip: return "lightbulb.fill"
        case .celebration: return "party.popper.fill"
        case .pattern: return "chart.line.uptrend.xyaxis"
        case .comparison: return "person.2.fill"
        }
    }
}

// MARK: - Insight Category

public enum InsightCategory: String, CaseIterable {
    case revenue = "Revenue"
    case audience = "Audience"
    case timing = "Timing"
    case location = "Location"
    case engagement = "Engagement"
    case growth = "Growth"
    
    public var icon: String {
        switch self {
        case .revenue: return "dollarsign.circle"
        case .audience: return "person.3"
        case .timing: return "clock"
        case .location: return "mappin.circle"
        case .engagement: return "heart.circle"
        case .growth: return "chart.line.uptrend.xyaxis.circle"
        }
    }
}

// MARK: - Insight Priority

public enum InsightPriority: Int, Comparable {
    case low = 0
    case medium = 1
    case high = 2
    case critical = 3
    
    public static func < (lhs: InsightPriority, rhs: InsightPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// MARK: - Insight Metric

public struct InsightMetric: Equatable {
    public let value: String
    public let label: String
    public let changePercent: Double?
    public let previousValue: String?
    
    public init(
        value: String,
        label: String,
        changePercent: Double? = nil,
        previousValue: String? = nil
    ) {
        self.value = value
        self.label = label
        self.changePercent = changePercent
        self.previousValue = previousValue
    }
}
