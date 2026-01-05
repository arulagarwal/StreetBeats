//
//  RevenueCard.swift
//  StreetBeats
//
//  Revenue display card with blue gradient background
//

import SwiftUI

struct RevenueCard: View {
    let period: String
    let amount: Double
    let previousAmount: Double?
    
    private var trend: String {
        guard let previous = previousAmount, previous > 0 else { return "" }
        let percentChange = ((amount - previous) / previous) * 100
        return String(format: "%+.0f%%", percentChange)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(period)
                .font(Typography.Caption.large)
                .foregroundColor(.white.opacity(0.8))
            
            Text(String(format: "$%.2f", amount))
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            if !trend.isEmpty {
                Text(trend)
                    .font(Typography.Caption.large)
                    .foregroundColor(.white.opacity(0.9))
            }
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
    }
}
