//
//  LocationCard.swift
//  StreetBeats
//
//  Location selection card for Go Live screen
//

import SwiftUI
import CoreLocation

struct LocationCard: View {
    let location: CLLocation?
    let address: String?
    let isEnabled: Bool
    let onTap: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Image(systemName: "location.fill")
                    .font(.title3)
                    .foregroundColor(AppColors.primary)
                
                Text("Current Location")
                    .font(Typography.Heading.h5)
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                if isEnabled {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppColors.success)
                } else {
                    Button("Change", action: onTap)
                        .font(Typography.Body.medium)
                        .foregroundColor(AppColors.primary)
                }
            }
            
            if let address = address {
                Text(address)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(2)
            } else {
                Text("Location not selected")
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
        .padding(Spacing.md)
        .background(isEnabled ? AppColors.primary.opacity(0.05) : AppColors.surface)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isEnabled ? AppColors.primary : AppColors.border, lineWidth: 1)
        )
        .onTapGesture(perform: onTap)
    }
}
