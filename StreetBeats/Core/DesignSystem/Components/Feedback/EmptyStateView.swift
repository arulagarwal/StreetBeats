//
//  EmptyStateView.swift
//  StreetBeats
//
//  Reusable Component - Empty State View
//

import SwiftUI

public struct EmptyStateView: View {
    let title: String
    let message: String
    let icon: String
    let action: (() -> Void)?
    let actionTitle: String?
    
    public init(
        title: String,
        message: String,
        icon: String = "magnifyingglass",
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.icon = icon
        self.action = action
        self.actionTitle = actionTitle
    }
    
    public var body: some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(ColorTokens.textSecondary)
            
            VStack(spacing: Spacing.sm) {
                Text(title)
                    .font(Typography.Heading.h4)
                    .foregroundColor(ColorTokens.textPrimary)
                
                Text(message)
                    .font(Typography.Body.small)
                    .foregroundColor(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            if let action = action, let actionTitle = actionTitle {
                PrimaryButton(
                    title: actionTitle,
                    size: .medium,
                    action: action
                )
                .frame(maxWidth: 200)
            }
        }
        .padding(Spacing.xl)
    }
}
