//
//  TransactionListItem.swift
//  StreetBeats
//
//  List item for transaction history
//

import SwiftUI

struct TransactionListItem: View {
    let type: TransactionType
    let title: String
    let subtitle: String
    let amount: Double
    let date: Date
    
    enum TransactionType {
        case tipSent
        case tipReceived
        
        var icon: String {
            switch self {
            case .tipSent: return "arrow.up.circle.fill"
            case .tipReceived: return "arrow.down.circle.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .tipSent: return AppColors.error
            case .tipReceived: return AppColors.success
            }
        }
    }
    
    var body: some View {
        HStack(spacing: Spacing.md) {
            // Transaction icon
            Image(systemName: type.icon)
                .font(.title2)
                .foregroundColor(type.color)
            
            // Details
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textPrimary)
                
                Text(subtitle)
                    .font(Typography.Caption.large)
                    .foregroundColor(AppColors.textSecondary)
            }
            
            Spacer()
            
            // Amount and date
            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "%@$%.2f", type == .tipSent ? "-" : "+", amount))
                    .font(Typography.Body.large)
                    .fontWeight(.semibold)
                    .foregroundColor(type.color)
                
                Text(formatDate(date))
                    .font(Typography.Caption.small)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, h:mm a"
        return formatter.string(from: date)
    }
}
