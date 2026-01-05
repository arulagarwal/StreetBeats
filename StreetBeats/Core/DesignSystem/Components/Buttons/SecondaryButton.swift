//
//  SecondaryButton.swift
//  StreetBeats
//
//  Secondary button with outline style
//

import SwiftUI

public struct SecondaryButton: View {
    let title: String
    let action: () -> Void
    var isLoading: Bool = false
    var isDisabled: Bool = false
    let size: PrimaryButton.ButtonSize
    
    public init(
        title: String,
        size: PrimaryButton.ButtonSize = .medium,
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
            ZStack {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: AppColors.primary))
                        .scaleEffect(0.8)
                } else {
                    Text(title)
                        .font(size.fontSize)
                        .fontWeight(.medium)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: size.height)
            .foregroundColor(isDisabled ? AppColors.textTertiary : AppColors.primary)
            .background(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: size.height / 4)
                    .stroke(isDisabled ? AppColors.neutral300 : AppColors.primary, lineWidth: 1.5)
            )
            .cornerRadius(size.height / 4)
        }
        .disabled(isDisabled || isLoading)
    }
}

#Preview {
    VStack(spacing: Spacing.md) {
        SecondaryButton(title: "Secondary", size: .small, action: {})
        SecondaryButton(title: "Secondary", size: .medium, action: {})
        SecondaryButton(title: "Secondary", size: .large, action: {})
        SecondaryButton(title: "Disabled", size: .medium, isDisabled: true, action: {})
    }
    .padding()
}
