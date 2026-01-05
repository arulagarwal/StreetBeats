//
//  GoLiveButton.swift
//  StreetBeats
//
//  Large blue CTA button for starting a live performance
//

import SwiftUI

struct GoLiveButton: View {
    let action: () -> Void
    let isEnabled: Bool
    
    init(isEnabled: Bool = true, action: @escaping () -> Void) {
        self.isEnabled = isEnabled
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "music.mic")
                    .font(.title2)
                Text("Go Live")
                    .font(Typography.Heading.h4)
                    .fontWeight(.bold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                isEnabled ? AppColors.primary : AppColors.neutral400
            )
            .cornerRadius(28)
        }
        .disabled(!isEnabled)
    }
}
