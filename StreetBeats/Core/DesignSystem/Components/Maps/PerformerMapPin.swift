//
//  PerformerMapPin.swift
//  StreetBeats
//
//  Blue circular map pin for performers on the discovery map
//

import SwiftUI
import MapKit

struct PerformerMapPin: View {
    let performer: String
    let isLive: Bool
    let isSelected: Bool
    
    var body: some View {
        ZStack {
            // Main pin circle
            Circle()
                .fill(isSelected ? AppColors.primaryDark : AppColors.primary)
                .frame(width: isSelected ? 50 : 40, height: isSelected ? 50 : 40)
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 3)
                )
                .shadow(radius: 4)
            
            // Icon
            Image(systemName: "music.note")
                .font(.system(size: isSelected ? 20 : 16))
                .foregroundColor(.white)
            
            // Live indicator
            if isLive {
                Circle()
                    .fill(Color.red)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: 2)
                    )
                    .offset(x: isSelected ? 15 : 12, y: isSelected ? -15 : -12)
            }
        }
        .animation(.spring(response: 0.3), value: isSelected)
    }
}
