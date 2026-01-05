//
//  BackButton.swift
//  StreetBeats
//
//  Design System - Back Button Component
//

import SwiftUI

public struct BackButton: View {
    let title: String?
    let action: () -> Void
    
    public init(title: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }
    
    public var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(ColorTokens.primary)
                
                if let title = title {
                    Text(title)
                        .font(Typography.Body.medium)
                        .foregroundColor(ColorTokens.primary)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}
