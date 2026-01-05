//
//  ProgressIndicator.swift
//  StreetBeats
//
//  Loading Component - Progress Indicator
//

import SwiftUI

public struct ProgressIndicator: View {
    let style: LoadingStyle
    let message: String?
    
    public enum LoadingStyle {
        case spinner
        case progress(value: Double)
    }
    
    public init(style: LoadingStyle = .spinner, message: String? = nil) {
        self.style = style
        self.message = message
    }
    
    public var body: some View {
        VStack(spacing: Spacing.md) {
            switch style {
            case .spinner:
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: AppColors.primary))
                    .scaleEffect(1.5)
                
            case .progress(let value):
                ProgressView(value: value)
                    .progressViewStyle(LinearProgressViewStyle(tint: AppColors.primary))
            }
            
            if let message = message {
                Text(message)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textSecondary)
            }
        }
        .padding(Spacing.lg)
    }
}
