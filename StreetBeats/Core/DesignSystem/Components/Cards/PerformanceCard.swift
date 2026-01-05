//
//  PerformanceCard.swift
//  StreetBeats
//
//  Design System - Performance Card Component (Fully Controlled)
//

import SwiftUI
import MapKit

public struct PerformanceCard: View {
    let performance: Performance
    let onTap: (() -> Void)?
    
    public init(performance: Performance, onTap: (() -> Void)? = nil) {
        self.performance = performance
        self.onTap = onTap
    }
    
    public var body: some View {
        Button(action: { onTap?() }) {
            CardView(padding: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    // Header Image/Map Preview
                    MapSnapshot(location: performance.location)
                        .frame(height: 120)
                        .overlay(
                            // Live Indicator
                            HStack {
                                if performance.isLive {
                                    StaticLiveIndicator()
                                }
                                Spacer()
                            }
                            .padding(Spacing.sm)
                        )
                    
                    // Content
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        // Title and Genre
                        HStack {
                            Text(performance.title)
                                .font(Typography.Heading.h5)
                                .foregroundColor(ColorTokens.textPrimary)
                                .lineLimit(1)
                            
                            Spacer()
                            
                            if let genre = performance.genre {
                                Text(genre.rawValue)
                                    .font(Typography.Caption.small)
                                    .foregroundColor(ColorTokens.primary)
                                    .padding(.horizontal, Spacing.sm)
                                    .padding(.vertical, Spacing.xxs)
                                    .background(ColorTokens.primary.opacity(0.1))
                                    .cornerRadius(4)
                            }
                        }
                        
                        // Performer Info
                        HStack(spacing: Spacing.xs) {
                            Image(systemName: "person.circle.fill")
                                .font(.caption)
                                .foregroundColor(ColorTokens.textSecondary)
                            Text(performance.performerName)
                                .font(Typography.Body.small)
                                .foregroundColor(ColorTokens.textSecondary)
                        }
                        
                        // Location
                        HStack(spacing: Spacing.xs) {
                            Image(systemName: "location.fill")
                                .font(.caption)
                                .foregroundColor(ColorTokens.textTertiary)
                            Text(performance.address ?? "Unknown Location")
                                .font(Typography.Caption.large)
                                .foregroundColor(ColorTokens.textTertiary)
                                .lineLimit(1)
                        }
                        
                        // Stats
                        HStack(spacing: Spacing.md) {
                            // Viewers
                            HStack(spacing: Spacing.xxs) {
                                Image(systemName: "eye.fill")
                                    .font(.caption2)
                                Text("\(performance.viewerCount)")
                                    .font(Typography.Caption.small)
                            }
                            .foregroundColor(ColorTokens.textTertiary)
                            
                            // Tips
                            HStack(spacing: Spacing.xxs) {
                                Image(systemName: "dollarsign.circle.fill")
                                    .font(.caption2)
                                Text("$\(performance.totalTips, specifier: "%.0f")")
                                    .font(Typography.Caption.small)
                            }
                            .foregroundColor(ColorTokens.success)
                            
                            Spacer()
                            
                            // Distance
                            if let distance = performance.distance {
                                Text("\(distance, specifier: "%.1f") km")
                                    .font(Typography.Caption.small)
                                    .foregroundColor(ColorTokens.textTertiary)
                            }
                        }
                    }
                    .padding(Spacing.md)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Map Snapshot View
public struct MapSnapshot: View {
    let location: CLLocation
    
    public init(location: CLLocation) {
        self.location = location
    }
    
    public var body: some View {
        // Placeholder for map snapshot
        ZStack {
            LinearGradient(
                colors: [ColorTokens.primary.opacity(0.3), ColorTokens.primary.opacity(0.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            Image(systemName: "map.fill")
                .font(.largeTitle)
                .foregroundColor(ColorTokens.primary.opacity(0.5))
        }
    }
}

// MARK: - Static Live Indicator (no animation)
public struct StaticLiveIndicator: View {
    
    public init() {}
    
    public var body: some View {
        HStack(spacing: Spacing.xs) {
            Circle()
                .fill(Color.red)
                .frame(width: 8, height: 8)
            
            Text("LIVE")
                .font(Typography.Caption.small)
                .fontWeight(.bold)
                .foregroundColor(.white)
        }
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.xs)
        .background(Color.red)
        .cornerRadius(4)
    }
}

// MARK: - Animated Live Indicator (controlled by parent)
public struct AnimatedLiveIndicator: View {
    @Binding var animationScale: Double // Parent controls animation value (0.0 to 1.0)
    
    public init(animationScale: Binding<Double>) {
        self._animationScale = animationScale
    }
    
    public var body: some View {
        HStack(spacing: Spacing.xs) {
            Circle()
                .fill(Color.red)
                .frame(width: 8, height: 8)
                .scaleEffect(1.0 + animationScale * 0.2)
            
            Text("LIVE")
                .font(Typography.Caption.small)
                .fontWeight(.bold)
                .foregroundColor(.white)
        }
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.xs)
        .background(Color.red)
        .cornerRadius(4)
    }
}
