//
//  ProgressBar.swift
//  StreetBeats
//
//  Design System - Progress Bar Component
//

import SwiftUI

public struct ProgressBar: View {
    let value: Double
    let total: Double
    let showLabel: Bool
    let height: CGFloat
    let backgroundColor: Color
    let foregroundColor: Color
    
    public init(
        value: Double,
        total: Double = 1.0,
        showLabel: Bool = false,
        height: CGFloat = 8,
        backgroundColor: Color = ColorTokens.neutral200,
        foregroundColor: Color = ColorTokens.primary
    ) {
        self.value = value
        self.total = total
        self.showLabel = showLabel
        self.height = height
        self.backgroundColor = backgroundColor
        self.foregroundColor = foregroundColor
    }
    
    private var progress: Double {
        guard total > 0 else { return 0 }
        return min(max(value / total, 0), 1)
    }
    
    public var body: some View {
        VStack(alignment: .trailing, spacing: Spacing.xs) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: height / 2)
                        .fill(backgroundColor)
                        .frame(height: height)
                    
                    // Progress
                    RoundedRectangle(cornerRadius: height / 2)
                        .fill(foregroundColor)
                        .frame(width: geometry.size.width * CGFloat(progress), height: height)
                        .animation(.spring(), value: progress)
                }
            }
            .frame(height: height)
            
            if showLabel {
                Text("\(Int(progress * 100))%")
                    .font(Typography.Caption.small)
                    .foregroundColor(ColorTokens.textSecondary)
            }
        }
    }
}
