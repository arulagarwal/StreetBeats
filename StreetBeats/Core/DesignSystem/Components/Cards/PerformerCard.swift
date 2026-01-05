//
//  PerformerCard.swift
//  StreetBeats
//
//  Performer card component matching the discovery screen design
//

import SwiftUI

struct PerformerCard: View {
    let name: String
    let genre: String
    let followersCount: Int
    let tipsReceived: Double
    let showsCount: Int
    let imageURL: String?
    let isLive: Bool
    let distance: Double?
    let onTap: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with avatar and live indicator
            HStack(alignment: .top, spacing: Spacing.md) {
                // Avatar
                AvatarView(imageURL: imageURL, size: 60)
                
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    HStack {
                        Text(name)
                            .font(Typography.Heading.h5)
                            .foregroundColor(AppColors.textPrimary)
                        
                        if isLive {
                            LiveIndicator(size: .small)
                        }
                    }
                    
                    Text(genre)
                        .font(Typography.Caption.large)
                        .foregroundColor(AppColors.textSecondary)
                    
                    if let distance = distance {
                        Text("\(String(format: "%.1f", distance)) miles away")
                            .font(Typography.Caption.small)
                            .foregroundColor(AppColors.textTertiary)
                    }
                }
                
                Spacer()
                
                // Follow button could go here if needed
            }
            .padding(Spacing.md)
            
            Divider()
                .background(AppColors.border)
            
            // Stats row
            HStack(spacing: 0) {
                StatItem(value: formatFollowers(followersCount), label: "Followers")
                    .frame(maxWidth: .infinity)
                
                Divider()
                    .frame(height: 40)
                    .background(AppColors.border)
                
                StatItem(value: "$\(Int(tipsReceived))", label: "Tips")
                    .frame(maxWidth: .infinity)
                
                Divider()
                    .frame(height: 40)
                    .background(AppColors.border)
                
                StatItem(value: "\(showsCount)", label: "Shows")
                    .frame(maxWidth: .infinity)
            }
            .padding(.vertical, Spacing.sm)
        }
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: AppColors.neutral900.opacity(0.08), radius: 4, x: 0, y: 2)
        .onTapGesture(perform: onTap)
    }
    
    private func formatFollowers(_ count: Int) -> String {
        if count >= 1000 {
            return String(format: "%.1fK", Double(count) / 1000.0)
        }
        return "\(count)"
    }
}

struct StatItem: View {
    let value: String
    let label: String
    
    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(Typography.Body.large)
                .fontWeight(.semibold)
                .foregroundColor(AppColors.textPrimary)
            
            Text(label)
                .font(Typography.Caption.small)
                .foregroundColor(AppColors.textTertiary)
        }
    }
}
