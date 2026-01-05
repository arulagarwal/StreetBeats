//
//  ErrorView.swift
//  StreetBeats
//
//  Design System - Error View Component
//

import SwiftUI

public struct ErrorView: View {
    let title: String
    let message: String
    let retryAction: (() -> Void)?
    let dismissAction: (() -> Void)?
    
    public init(
        title: String = "Something went wrong",
        message: String,
        retryAction: (() -> Void)? = nil,
        dismissAction: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.retryAction = retryAction
        self.dismissAction = dismissAction
    }
    
    public var body: some View {
        VStack(spacing: Spacing.lg) {
            // Error Icon
            ZStack {
                Circle()
                    .fill(ColorTokens.error.opacity(0.1))
                    .frame(width: 80, height: 80)
                
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(ColorTokens.error)
            }
            
            // Title
            Text(title)
                .font(Typography.Heading.h4)
                .foregroundColor(ColorTokens.textPrimary)
                .multilineTextAlignment(.center)
            
            // Message
            Text(message)
                .font(Typography.Body.medium)
                .foregroundColor(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            
            // Actions
            HStack(spacing: Spacing.md) {
                if let dismissAction = dismissAction {
                    Button(action: dismissAction) {
                        Text("Dismiss")
                            .font(Typography.Body.medium)
                            .foregroundColor(ColorTokens.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(ColorTokens.border, lineWidth: 1)
                            )
                    }
                }
                
                if let retryAction = retryAction {
                    Button(action: retryAction) {
                        Text("Try Again")
                            .font(Typography.Body.medium)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(ColorTokens.primary)
                            .cornerRadius(12)
                    }
                }
            }
            .padding(.top, Spacing.sm)
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity)
        .background(ColorTokens.surface)
        .cornerRadius(20)
        .shadow(radius: 10)
    }
}
