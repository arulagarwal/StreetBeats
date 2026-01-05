//
//  SuccessView.swift
//  StreetBeats
//
//  Design System - Success View Component
//

import SwiftUI

public struct SuccessView: View {
    let title: String
    let message: String?
    let action: (() -> Void)?
    let actionTitle: String?
    
    public init(
        title: String,
        message: String? = nil,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }
    
    public var body: some View {
        VStack(spacing: Spacing.lg) {
            // Success Animation
            ZStack {
                Circle()
                    .fill(ColorTokens.success.opacity(0.1))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(ColorTokens.success)
            }
            
            // Title
            Text(title)
                .font(Typography.Heading.h3)
                .foregroundColor(ColorTokens.textPrimary)
                .multilineTextAlignment(.center)
            
            // Message
            if let message = message {
                Text(message)
                    .font(Typography.Body.medium)
                    .foregroundColor(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            // Action Button
            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(Typography.Body.medium)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: 200)
                        .frame(height: 44)
                        .background(ColorTokens.success)
                        .cornerRadius(12)
                }
                .padding(.top, Spacing.md)
            }
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
