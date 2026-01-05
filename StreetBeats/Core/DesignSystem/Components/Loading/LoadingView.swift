//
//  LoadingView.swift
//  StreetBeats
//
//  Reusable Component - Loading View
//

import SwiftUI

public struct LoadingView: View {
    let style: LoadingStyle
    let message: String?
    
    public enum LoadingStyle {
        case spinner
        case progress(value: Double)
        case skeleton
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
                    .progressViewStyle(CircularProgressViewStyle(tint: ColorTokens.primary))
                    .scaleEffect(1.5)
                
            case .progress(let value):
                ProgressView(value: value)
                    .progressViewStyle(LinearProgressViewStyle(tint: ColorTokens.primary))
                
            case .skeleton:
                SkeletonView()
            }
            
            if let message = message {
                Text(message)
                    .font(Typography.Body.medium)
                    .foregroundColor(ColorTokens.textSecondary)
            }
        }
        .padding(Spacing.lg)
        .background(Color.white.opacity(0.95))
        .cornerRadius(12)
        .shadow(radius: 4)
    }
}
