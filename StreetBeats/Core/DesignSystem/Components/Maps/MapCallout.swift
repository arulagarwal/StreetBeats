//
//  MapCallout.swift
//  StreetBeats
//
//  Design System - Map Callout Component
//

import SwiftUI
import MapKit

public struct MapCallout: View {
    let performance: Performance
    let onTipTap: () -> Void
    let onDirectionsTap: () -> Void
    
    public init(
        performance: Performance,
        onTipTap: @escaping () -> Void,
        onDirectionsTap: @escaping () -> Void
    ) {
        self.performance = performance
        self.onTipTap = onTipTap
        self.onDirectionsTap = onDirectionsTap
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            // Header
            HStack {
                if performance.isLive {
                    HStack(spacing: Spacing.xxs) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 8, height: 8)
                        Text("LIVE")
                            .font(Typography.Caption.small)
                            .fontWeight(.bold)
                            .foregroundColor(Color.red)
                    }
                }
                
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
            
            // Title
            Text(performance.title)
                .font(Typography.Heading.h5)
                .foregroundColor(ColorTokens.textPrimary)
                .lineLimit(2)
            
            // Performer
            Text("by \(performance.performerName)")
                .font(Typography.Body.small)
                .foregroundColor(ColorTokens.textSecondary)
            
            // Stats
            HStack(spacing: Spacing.md) {
                Label("\(performance.viewerCount)", systemImage: "eye.fill")
                    .font(Typography.Caption.large)
                    .foregroundColor(ColorTokens.textTertiary)
                
                Label("$\(performance.totalTips, specifier: "%.0f")", systemImage: "dollarsign.circle.fill")
                    .font(Typography.Caption.large)
                    .foregroundColor(ColorTokens.success)
            }
            
            // Actions
            HStack(spacing: Spacing.sm) {
                Button(action: onDirectionsTap) {
                    Label("Directions", systemImage: "location.fill")
                        .font(Typography.Caption.large)
                        .foregroundColor(ColorTokens.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(ColorTokens.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(ColorTokens.primary, lineWidth: 1)
                        )
                        .cornerRadius(8)
                }
                
                Button(action: onTipTap) {
                    Label("Send Tip", systemImage: "dollarsign.circle.fill")
                        .font(Typography.Caption.large)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(ColorTokens.primary)
                        .cornerRadius(8)
                }
            }
        }
        .padding(Spacing.md)
        .background(ColorTokens.surface)
        .cornerRadius(12)
        .shadow(radius: 8)
        .frame(width: 280)
    }
}
