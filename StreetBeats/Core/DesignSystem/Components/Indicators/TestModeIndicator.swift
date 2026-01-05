//
//  TestModeIndicator.swift
//  StreetBeats
//
//  Test mode indicator for payment testing
//

import SwiftUI

struct TestModeIndicator: View {
    let isActive: Bool
    
    init(isActive: Bool = true) {
        self.isActive = isActive
    }
    
    var body: some View {
        if isActive {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundColor(AppColors.warning)
                
                Text("Test Mode Active")
                    .font(Typography.Caption.large)
                    .foregroundColor(AppColors.textSecondary)
                
                Text("100% of your tip goes directly to the artist")
                    .font(Typography.Caption.small)
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(AppColors.warning.opacity(0.1))
            .cornerRadius(8)
        }
    }
}
