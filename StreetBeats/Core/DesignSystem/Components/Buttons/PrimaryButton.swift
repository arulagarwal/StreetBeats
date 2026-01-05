//
//  PrimaryButton.swift
//  StreetBeats
//
//  Reusable Component - Primary Button
//

import SwiftUI

public struct PrimaryButton: View {
    let title: String
    let action: () -> Void
    let isLoading: Bool
    let isDisabled: Bool
    let size: ButtonSize
    
    public enum ButtonSize {
        case small, medium, large
        
        var height: CGFloat {
            switch self {
            case .small: return 36
            case .medium: return 44
            case .large: return 56
            }
        }
        
        var fontSize: Font {
            switch self {
            case .small: return Typography.Body.small
            case .medium: return Typography.Body.medium
            case .large: return Typography.Body.large
            }
        }
    }
    
    public init(
        title: String,
        size: ButtonSize = .medium,
        isLoading: Bool = false,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.size = size
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.action = action
    }
    
    public var body: some View {
        Button(action: action) {
            HStack {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: AppColors.textOnPrimary))
                        .scaleEffect(0.8)
                } else {
                    Text(title)
                        .font(size.fontSize)
                        .fontWeight(.semibold)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: size.height)
            .background(isDisabled || isLoading ? AppColors.neutral400 : AppColors.primary)
            .foregroundColor(AppColors.textOnPrimary)
            .cornerRadius(12)
        }
        .disabled(isDisabled || isLoading)
    }
}
