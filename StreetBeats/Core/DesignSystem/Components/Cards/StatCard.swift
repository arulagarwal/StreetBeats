//
//  StatCard.swift
//  StreetBeats
//
//  Design System - Stat Card Component
//

import SwiftUI

public struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String?
    let icon: String
    let color: Color
    let trend: TrendDirection?
    
    public enum TrendDirection {
        case up(Double)
        case down(Double)
        case neutral
        
        var icon: String {
            switch self {
            case .up: return "arrow.up.right"
            case .down: return "arrow.down.right"
            case .neutral: return "minus"
            }
        }
        
        var color: Color {
            switch self {
            case .up: return ColorTokens.success
            case .down: return ColorTokens.error
            case .neutral: return ColorTokens.textSecondary
            }
        }
    }
    
    public init(
        title: String,
        value: String,
        subtitle: String? = nil,
        icon: String,
        color: Color = ColorTokens.primary,
        trend: TrendDirection? = nil
    ) {
        self.title = title
        self.value = value
        self.subtitle = subtitle
        self.icon = icon
        self.color = color
        self.trend = trend
    }
    
    public var body: some View {
        CardView(padding: Spacing.md) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                // Header
                HStack {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundColor(color)
                        .frame(width: 32, height: 32)
                        .background(color.opacity(0.1))
                        .cornerRadius(8)
                    
                    Spacer()
                    
                    if let trend = trend {
                        HStack(spacing: Spacing.xxs) {
                            Image(systemName: trend.icon)
                                .font(.caption)
                            if case let .up(value) = trend {
                                Text("+\(value, specifier: "%.1f")%")
                                    .font(Typography.Caption.small)
                            } else if case let .down(value) = trend {
                                Text("-\(value, specifier: "%.1f")%")
                                    .font(Typography.Caption.small)
                            }
                        }
                        .foregroundColor(trend.color)
                    }
                }
                
                // Value
                Text(value)
                    .font(Typography.Heading.h2)
                    .foregroundColor(ColorTokens.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                
                // Title
                Text(title)
                    .font(Typography.Body.small)
                    .foregroundColor(ColorTokens.textSecondary)
                
                // Subtitle
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(Typography.Caption.large)
                        .foregroundColor(ColorTokens.textTertiary)
                }
            }
        }
    }
}
